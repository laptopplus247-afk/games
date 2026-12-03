/* Nhúng game vào đầu 3 trang game (bàn Web SEO, 02/12). Dán vào ô mã tuỳ chỉnh head của admin.
   Chạy được cả khi Nuxt chuyển trang không tải lại (kiểm lặp + chống chèn trùng). */
(function(){
  var G={
    '/ghep-chu-viet':'https://laptopplus247-afk.github.io/games/ghep-chu-viet/',
    '/go-phim-viet':'https://laptopplus247-afk.github.io/games/go-phim-viet/',
    '/be-thong-minh':'https://laptopplus247-afk.github.io/games/be-thong-minh/',
    '/hieu-may-tinh':'https://laptopplus247-afk.github.io/games/hieu-may-tinh/',
    '/nhan-dien-lua-dao':'https://laptopplus247-afk.github.io/games/nhan-dien-lua-dao/',
    '/trang-nguyen-viet':'https://laptopplus247-afk.github.io/games/trang-nguyen-viet/'
  };
  function path(){return location.pathname.replace(/\/+$/,'')||'/';}
  function place(){
    var p=path(), src=G[p], old=document.getElementById('lp-game-frame');
    if(!src){ if(old) old.remove(); return; }
    if(old && old.getAttribute('data-p')===p) return;
    if(old) old.remove();
    var h=document.querySelector('main h1, .page-content h1, article h1, h1');
    if(!h) return;
    var box=document.createElement('div'); box.id='lp-game-frame'; box.setAttribute('data-p',p);
    box.style.cssText='margin:12px 0 20px;width:100%;';
    var f=document.createElement('iframe');
    f.src=src; f.title=(h.textContent||'Trò chơi').trim();
    f.setAttribute('loading','eager');
    f.setAttribute('allow','fullscreen; clipboard-write; web-share');
    f.setAttribute('sandbox','allow-scripts allow-same-origin allow-popups allow-popups-to-escape-sandbox allow-downloads');
    f.style.cssText='width:100%;height:min(86vh,780px);min-height:560px;border:1px solid #d5deee;border-radius:12px;background:#fff;display:block;';
    box.appendChild(f);
    h.insertAdjacentElement('afterend',box);
  }
  addEventListener('message',function(e){
    if(e.origin!=='https://laptopplus247-afk.github.io')return;
    var d=e.data, fr=document.querySelector('#lp-game-frame iframe');
    if(d&&d.type==='game-height'&&fr&&d.height>300){fr.style.height=Math.min(Math.ceil(d.height)+2,3000)+'px';fr.style.minHeight='0';}
  });
  function fixLinks(){
    var as=document.querySelectorAll('a[target="_blank"]');
    for(var i=0;i<as.length;i++){
      var a=as[i];
      try{
        if(a.hostname!==location.hostname) continue;
        if(/chơi ngay|cho bé chơi|luyện gõ ngay/i.test(a.textContent||'')) continue;
        a.removeAttribute('target');
      }catch(e){}
    }
  }
  setInterval(function(){place();fixLinks();},600);
  place();fixLinks();
})();
