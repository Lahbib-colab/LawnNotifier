/* LawnNotifier — pont natif iOS (Capacitor).
   Chargé uniquement dans l'app native. Sans effet dans un navigateur. */
(function(){
  'use strict';
  var C = window.Capacitor;
  if(!C || !C.isNativePlatform || !C.isNativePlatform()) return;
  var P = C.Plugins || {};
  document.documentElement.classList.add('native-app');

  /* ── Haptique : navigator.vibrate → Taptic Engine ── */
  navigator.vibrate = function(ms){
    try{
      var H = P.Haptics; if(!H) return false;
      var d = (typeof ms === 'number') ? ms : (ms && ms[0]) || 10;
      H.impact({ style: d >= 30 ? 'MEDIUM' : 'LIGHT' });
      return true;
    }catch(e){ return false; }
  };

  /* ── Notifications locales : API Notification émulée ── */
  var LN = P.LocalNotifications;
  var _perm = 'default';
  function mapPerm(p){ return p === 'granted' ? 'granted' : p === 'denied' ? 'denied' : 'default'; }
  function refreshPerm(){
    if(!LN) return Promise.resolve(_perm);
    return LN.checkPermissions().then(function(r){ _perm = mapPerm(r.display); return _perm; }).catch(function(){ return _perm; });
  }
  var _id = 1000;
  function NativeNotification(title, opts){
    opts = opts || {};
    if(LN) LN.schedule({ notifications: [{
      id: ++_id, title: title, body: opts.body || '',
      schedule: { at: new Date(Date.now() + 400) }
    }]}).catch(function(){});
  }
  Object.defineProperty(NativeNotification, 'permission', { get: function(){ return _perm; } });
  NativeNotification.requestPermission = function(cb){
    var p = LN ? LN.requestPermissions().then(function(r){ _perm = mapPerm(r.display); return _perm; })
               : Promise.resolve('denied');
    if(typeof cb === 'function') p.then(cb);
    return p;
  };
  window.Notification = NativeNotification;
  refreshPerm();

  /* ── Planification réelle (fonctionne app fermée) ── */
  var SCHEDULE_TAG = 'lawn';
  function hashId(str){ var h = 7; for(var i=0;i<str.length;i++) h = (h*31 + str.charCodeAt(i)) | 0; return Math.abs(h) % 900000 + 1; }
  window.scheduleLocalPush = function(){
    if(!LN || _perm !== 'granted') return;
    var S_ = (typeof S !== 'undefined') ? S : null; if(!S_ || !S_.schedule) return;
    var tm = '09:00';
    try{ tm = localStorage.getItem('ln_notifTime') || '09:00'; }catch(e){}
    try{ var v = JSON.parse(tm); if(typeof v === 'string') tm = v; }catch(e){}
    var hm = String(tm).split(':').map(Number), hh = hm[0] || 9, mm = hm[1] || 0;
    var now = Date.now(), list = [];
    function fmt(d){ try{ return window.fmtDate ? window.fmtDate(d) : d.toLocaleDateString('fr-FR'); }catch(e){ return ''; } }
    S_.schedule.filter(function(e){ return e.type !== 'done' && e.diff >= 0; }).slice(0, 30).forEach(function(ev){
      var day = new Date(ev.date); day.setHours(hh, mm, 0, 0);
      if(day.getTime() > now) list.push({ id: hashId('d' + day.toDateString()), title: 'LawnNotifier',
        body: 'Jour de tonte — ' + fmt(ev.date), schedule: { at: day }, extra: { tag: SCHEDULE_TAG } });
      var eve = new Date(ev.date); eve.setDate(eve.getDate() - 1); eve.setHours(20, 0, 0, 0);
      if(eve.getTime() > now) list.push({ id: hashId('e' + eve.toDateString()), title: 'LawnNotifier',
        body: 'Tonte demain — ' + fmt(ev.date), schedule: { at: eve }, extra: { tag: SCHEDULE_TAG } });
    });
    LN.getPending().then(function(r){
      var old = (r.notifications || []).filter(function(n){ return n.extra && n.extra.tag === SCHEDULE_TAG; });
      return old.length ? LN.cancel({ notifications: old.map(function(n){ return { id: n.id }; }) }) : null;
    }).then(function(){ return list.length ? LN.schedule({ notifications: list }) : null; })
      .catch(function(e){ console.warn('[native] schedule', e); });
  };

  /* ── Bouton « activer les notifications » ── */
  window.requestPush = function(){
    var denied = (_perm === 'denied');
    if(denied){ if(window.showToast) window.showToast('Bloquées — Réglages iOS › LawnNotifier'); return Promise.resolve(); }
    return NativeNotification.requestPermission().then(function(p){
      if(p === 'granted'){ if(window.showToast) window.showToast('Notifications activées'); window.scheduleLocalPush(); }
      else if(window.showToast) window.showToast('Permission refusée');
      try{ window.updateNotifBanner && window.updateNotifBanner(); window.updatePushUI && window.updatePushUI(); }catch(e){}
    });
  };
  window.getPushSubscription = function(){ return Promise.resolve(null); };

  /* ── Barre d'état + écran de démarrage + retour au premier plan ── */
  try{ P.StatusBar && P.StatusBar.setStyle({ style: 'DARK' }); }catch(e){}
  window.addEventListener('load', function(){
    setTimeout(function(){ try{ P.SplashScreen && P.SplashScreen.hide({ fadeOutDuration: 250 }); }catch(e){} }, 350);
    refreshPerm().then(function(){ try{ window.updateNotifBanner && window.updateNotifBanner(); window.scheduleLocalPush(); }catch(e){} });
  });
  if(P.App && P.App.addListener){
    P.App.addListener('appStateChange', function(st){
      if(st.isActive) refreshPerm().then(function(){ try{ window.updateNotifBanner && window.updateNotifBanner(); window.scheduleLocalPush(); }catch(e){} });
    });
  }

})();
