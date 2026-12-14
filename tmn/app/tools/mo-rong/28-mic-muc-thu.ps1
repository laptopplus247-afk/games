# 28-mic-muc-thu.ps1 - 14/12: (1) trong boot, bao "dang nap driver" toi khi boot nap xong driver (loa/micro co the len cham ~1 phut);
# (2) nap xong thi dua muc thu micro len cao nhat + bo tat tieng, ghi muc truoc/sau vao nhat ky. Chi chay trong USB boot (X:). Khong sua tep app.
if ($env:SystemDrive -eq 'X:') {
    try {
        if (-not ('TmnMT.Muc' -as [type])) {
            Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using System.Text;
namespace TmnMT {
  [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class MMDeviceEnumerator {}
  [Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDeviceEnumerator {
    [PreserveSig] int EnumAudioEndpoints(int dataFlow, int stateMask, out IMMDeviceCollection devices);
  }
  [Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDeviceCollection {
    [PreserveSig] int GetCount(out int count);
    [PreserveSig] int Item(int index, out IMMDevice device);
  }
  [Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDevice {
    [PreserveSig] int Activate(ref Guid iid, int clsCtx, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object iface);
  }
  [Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioEndpointVolume {
    [PreserveSig] int RegisterControlChangeNotify(IntPtr p);
    [PreserveSig] int UnregisterControlChangeNotify(IntPtr p);
    [PreserveSig] int GetChannelCount(out int n);
    [PreserveSig] int SetMasterVolumeLevel(float db, ref Guid ctx);
    [PreserveSig] int SetMasterVolumeLevelScalar(float v, ref Guid ctx);
    [PreserveSig] int GetMasterVolumeLevel(out float db);
    [PreserveSig] int GetMasterVolumeLevelScalar(out float v);
    [PreserveSig] int SetChannelVolumeLevel(int ch, float db, ref Guid ctx);
    [PreserveSig] int SetChannelVolumeLevelScalar(int ch, float v, ref Guid ctx);
    [PreserveSig] int GetChannelVolumeLevel(int ch, out float db);
    [PreserveSig] int GetChannelVolumeLevelScalar(int ch, out float v);
    [PreserveSig] int SetMute([MarshalAs(UnmanagedType.Bool)] bool mute, ref Guid ctx);
    [PreserveSig] int GetMute([MarshalAs(UnmanagedType.Bool)] out bool mute);
    [PreserveSig] int GetVolumeStepInfo(out int step, out int steps);
    [PreserveSig] int VolumeStepUp(ref Guid ctx);
    [PreserveSig] int VolumeStepDown(ref Guid ctx);
    [PreserveSig] int QueryHardwareSupport(out int mask);
    [PreserveSig] int GetVolumeRange(out float min, out float max, out float inc);
  }
  public static class Muc {
    // Dua moi micro dang hoat dong len muc thu cao nhat, bo tat tieng. Tra ve chuoi mo ta truoc/sau.
    public static string NangMicro() {
      StringBuilder sb = new StringBuilder();
      IMMDeviceEnumerator en = (IMMDeviceEnumerator)(new MMDeviceEnumerator());
      IMMDeviceCollection col; int hr = en.EnumAudioEndpoints(1, 1, out col);
      if (hr != 0 || col == null) return "khong liet ke duoc micro, ma " + hr;
      int n; col.GetCount(out n); sb.Append("so micro: " + n);
      Guid iid = new Guid("5CDF2C82-841E-4546-9722-0CF74078229A"); Guid ctx = Guid.Empty;
      for (int i = 0; i < n; i++) {
        IMMDevice d; if (col.Item(i, out d) != 0 || d == null) continue;
        object o; if (d.Activate(ref iid, 23, IntPtr.Zero, out o) != 0 || o == null) { sb.Append(" | mic " + i + ": khong mo duoc"); continue; }
        IAudioEndpointVolume v = (IAudioEndpointVolume)o;
        float s0, db0, mn, mx, inc, s1, db1; bool m0;
        v.GetMasterVolumeLevelScalar(out s0); v.GetMasterVolumeLevel(out db0); v.GetVolumeRange(out mn, out mx, out inc); v.GetMute(out m0);
        int r1 = v.SetMute(false, ref ctx); int r2 = v.SetMasterVolumeLevelScalar(1.0f, ref ctx);
        v.GetMasterVolumeLevelScalar(out s1); v.GetMasterVolumeLevel(out db1);
        sb.Append(" | mic " + i + ": truoc " + Math.Round(s0 * 100) + "% (" + Math.Round(db0, 1) + " dB), tat tieng " + (m0 ? "co" : "khong") + ", khoang " + Math.Round(mn, 1) + ".." + Math.Round(mx, 1) + " dB -> sau " + Math.Round(s1 * 100) + "% (" + Math.Round(db1, 1) + " dB), ma " + r1 + "/" + r2);
      }
      return sb.ToString();
    }
  }
}
"@
        }
    } catch { try { Write-AppLog ('mic muc thu: khong nap duoc bo chinh muc: ' + $_.Exception.Message) } catch {} }

    $script:tmnMTdem = 0
    $script:tmnMTxong = $false
    $script:tmnMTchu = ''
    $script:tmnMTtimer = New-Object System.Windows.Forms.Timer
    $script:tmnMTtimer.Interval = 3000
    $script:tmnMTtimer.Add_Tick({
        try {
            $script:tmnMTdem++
            $tmnMTco = Test-Path 'X:\tmn-nap-xong.txt'
            if (-not $tmnMTco -and $script:tmnMTdem -lt 60) {
                # chi ghi de dong trang thai khi dong do con la cua minh hoac la dong mac dinh, khong de len thong bao cua bai test
                $tmnMTmoi = 'Đang nạp driver cho máy này (loa, micro, Wi-Fi)... chờ dòng này mất rồi hãy test loa, micro. Đã ' + ($script:tmnMTdem * 3) + ' giây.'
                try { if ($status.Text -eq $script:tmnMTchu -or $status.Text -like 'Bấm QUÉT MÁY*' -or $status.Text -like 'Đang nạp driver*') { $status.Text = $tmnMTmoi; $script:tmnMTchu = $tmnMTmoi } } catch {}
                return
            }
            $script:tmnMTtimer.Stop()
            try { if ($status.Text -eq $script:tmnMTchu -and $script:tmnMTchu) { $status.Text = 'Đã nạp xong driver. Test loa, micro được rồi.' } } catch {}
            $tmnMTkq = ''
            try { if ('TmnMT.Muc' -as [type]) { $tmnMTkq = [TmnMT.Muc]::NangMicro() } else { $tmnMTkq = 'khong co bo chinh muc' } } catch { $tmnMTkq = 'loi ' + $_.Exception.Message }
            try { Write-AppLog ('mic muc thu: nap xong ' + $(if ($tmnMTco) { 'co' } else { 'het gio cho' }) + ' sau ' + ($script:tmnMTdem * 3) + ' giay | ' + $tmnMTkq) } catch {}
        } catch {}
    })
    $script:tmnMTtimer.Start()
}
