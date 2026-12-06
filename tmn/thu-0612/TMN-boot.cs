// TMN-boot.exe - bo cai nhe app TMN (ban USB 06/12, sep 22:00: mo exe de cai app TMN, tao boot trong app).
// Bien dich tren Windows (csc .NET 4 co san): csc /nologo /target:winexe /win32icon:tmn.ico /win32manifest:TMN-boot.manifest /out:TMN-boot.exe TMN-boot.cs
// Lam: tai capnhat\updater.ps1 tu kenh online cua shop -> chay updater vao C:\Program Files\Test May Nhanh (thu muc trong = tai du app) -> loi tat "Test May Nhanh" ngoai man hinh -> mo app.
// Da cai roi thi chi cap nhat nhanh + mo app. Khong dung o nao khac, khong format.
using System; using System.Diagnostics; using System.Drawing; using System.IO; using System.Net; using System.Threading; using System.Windows.Forms;
static class P {
  static string[] Nguon = { "https://laptopplus247-afk.github.io/games/tmn/app/", "https://raw.githubusercontent.com/laptopplus247-afk/games/main/tmn/app/" };
  [STAThread] static void Main() {
    Application.EnableVisualStyles();
    string dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "Test May Nhanh");
    Form f = new Form(); f.Text = "Test Máy Nhanh"; f.Size = new Size(420, 140); f.StartPosition = FormStartPosition.CenterScreen; f.FormBorderStyle = FormBorderStyle.FixedDialog; f.MaximizeBox = false;
    try { f.Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }
    Label l = new Label(); l.Text = "Đang cài app TMN..."; l.SetBounds(16, 14, 380, 24); f.Controls.Add(l);
    ProgressBar b = new ProgressBar(); b.Style = ProgressBarStyle.Marquee; b.SetBounds(16, 46, 372, 20); f.Controls.Add(b);
    string loi = null;
    Thread t = new Thread(() => { try { Cai(dir, s => f.BeginInvoke((Action)(() => l.Text = s))); } catch (Exception e) { loi = e.Message; } f.BeginInvoke((Action)(() => f.Close())); });
    f.Shown += (o, e) => t.Start();
    Application.Run(f);
    if (loi != null) { MessageBox.Show("Chưa cài được: " + loi + "\nKiểm tra mạng rồi mở lại.", "Test Máy Nhanh"); return; }
    Mo(dir);
  }
  static void Cai(string dir, Action<string> st) {
    ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072;
    string cn = Path.Combine(dir, "capnhat"); Directory.CreateDirectory(cn);
    string up = Path.Combine(cn, "updater.ps1"); string dung = null;
    foreach (string n in Nguon) { try { using (WebClient w = new WebClient()) w.DownloadFile(n + "capnhat/updater.ps1?t=" + DateTime.UtcNow.Ticks, up); dung = n; break; } catch { } }
    if (dung == null) throw new Exception("không tải được bộ cập nhật");
    st(File.Exists(Path.Combine(dir, "TestMayNhanh.ps1")) ? "Đang cập nhật app TMN..." : "Đang tải app TMN (vài phút)...");
    ProcessStartInfo si = new ProcessStartInfo("powershell.exe", "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + up + "\" -Root \"" + dir + "\" -Base \"" + dung + "\" -Auto");
    si.UseShellExecute = false; si.CreateNoWindow = true;
    using (Process p = Process.Start(si)) { p.WaitForExit(30 * 60 * 1000); }
    if (!File.Exists(Path.Combine(dir, "TestMayNhanh.ps1"))) { string kq = Path.Combine(cn, "ket-qua.txt"); throw new Exception(File.Exists(kq) ? File.ReadAllText(kq).Trim() : "tải app chưa xong"); }
    st("Tạo lối tắt...");
    string ico = Path.Combine(dir, "desktop\\tmn.ico");
    string lnk = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.CommonDesktopDirectory), "Test Máy Nhanh.lnk");
    string ps = "$s=(New-Object -ComObject WScript.Shell).CreateShortcut('" + lnk.Replace("'", "''") + "');$s.TargetPath='powershell.exe';$s.Arguments='-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File \"" + Path.Combine(dir, "TestMayNhanh.ps1") + "\"';$s.WorkingDirectory='" + dir + "';$s.WindowStyle=7;" + (File.Exists(ico) ? "$s.IconLocation='" + ico + "';" : "") + "$s.Save()";
    ProcessStartInfo s2 = new ProcessStartInfo("powershell.exe", "-NoProfile -ExecutionPolicy Bypass -Command \"" + ps.Replace("\"", "\\\"") + "\""); s2.UseShellExecute = false; s2.CreateNoWindow = true;
    using (Process p = Process.Start(s2)) { p.WaitForExit(60000); }
  }
  static void Mo(string dir) {
    ProcessStartInfo si = new ProcessStartInfo("powershell.exe", "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File \"" + Path.Combine(dir, "TestMayNhanh.ps1") + "\"");
    si.UseShellExecute = false; si.CreateNoWindow = true; si.WorkingDirectory = dir; Process.Start(si);
  }
}
