/* ═══════════════════════════════════════════════════
   فلوسك – Professional Landing v3.0 – JS
═══════════════════════════════════════════════════ */
(function () {
  'use strict';

  /* ── Hero Particles (Canvas) ─────────────────── */
  const canvas = document.getElementById('heroParticles');
  if (canvas) {
    const ctx = canvas.getContext('2d');
    let particles = [];
    function resizeCanvas() {
      canvas.width = canvas.offsetWidth;
      canvas.height = canvas.offsetHeight;
    }
    resizeCanvas();
    window.addEventListener('resize', resizeCanvas);

    function createParticle() {
      return {
        x: Math.random() * canvas.width,
        y: Math.random() * canvas.height,
        r: Math.random() * 2 + 0.5,
        dx: (Math.random() - 0.5) * 0.4,
        dy: (Math.random() - 0.5) * 0.4,
        o: Math.random() * 0.4 + 0.1
      };
    }
    for (let i = 0; i < 80; i++) particles.push(createParticle());

    function drawParticles() {
      ctx.clearRect(0, 0, canvas.width, canvas.height);
      particles.forEach(p => {
        ctx.beginPath();
        ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2);
        ctx.fillStyle = 'rgba(212,175,55,' + p.o + ')';
        ctx.fill();
        p.x += p.dx;
        p.y += p.dy;
        if (p.x < 0 || p.x > canvas.width) p.dx *= -1;
        if (p.y < 0 || p.y > canvas.height) p.dy *= -1;
      });
      for (let i = 0; i < particles.length; i++) {
        for (let j = i + 1; j < particles.length; j++) {
          const dx = particles[i].x - particles[j].x;
          const dy = particles[i].y - particles[j].y;
          const dist = Math.sqrt(dx * dx + dy * dy);
          if (dist < 120) {
            ctx.beginPath();
            ctx.moveTo(particles[i].x, particles[i].y);
            ctx.lineTo(particles[j].x, particles[j].y);
            ctx.strokeStyle = 'rgba(0,122,51,' + (0.06 * (1 - dist / 120)) + ')';
            ctx.stroke();
          }
        }
      }
      requestAnimationFrame(drawParticles);
    }
    drawParticles();
  }

  /* ── Typed Text Animation ────────────────────── */
  const typedEl = document.getElementById('typedText');
  if (typedEl) {
    const phrases = ['\u0628\u0635\u0648\u062a\u0643 \ud83c\udfa4', '\u0628\u0630\u0643\u0627\u0621 \ud83e\udde0', '\u0628\u0633\u0647\u0648\u0644\u0629 \u2728', '\u0628\u0623\u0645\u0627\u0646 \ud83d\udd12', '\u0628\u0627\u0644\u0639\u0631\u0627\u0642\u064a \ud83c\uddee\ud83c\uddf6'];
    let pi = 0, ci = 0, deleting = false;
    function typeStep() {
      const current = phrases[pi];
      if (!deleting) {
        typedEl.textContent = current.substring(0, ci + 1);
        ci++;
        if (ci === current.length) {
          deleting = true;
          setTimeout(typeStep, 2000);
          return;
        }
        setTimeout(typeStep, 100);
      } else {
        typedEl.textContent = current.substring(0, ci);
        ci--;
        if (ci < 0) {
          deleting = false;
          ci = 0;
          pi = (pi + 1) % phrases.length;
          setTimeout(typeStep, 400);
          return;
        }
        setTimeout(typeStep, 50);
      }
    }
    typeStep();
  }

  /* ── Voice Bubble Text Rotation ──────────────── */
  const vbText = document.getElementById('voiceBubbleText');
  if (vbText) {
    const cmds = [
      '\u0623\u0636\u0641 \u0645\u0635\u0631\u0648\u0641 25 \u0623\u0644\u0641 \u0637\u0639\u0627\u0645',
      '\u0643\u0645 \u0631\u0635\u064a\u062f\u064a\u061f',
      '\u0623\u0636\u0641 \u062f\u062e\u0644 \u0645\u0644\u064a\u0648\u0646 \u0631\u0627\u062a\u0628',
      '\u0634\u0644\u0648\u0646 \u0635\u062d\u062a\u064a \u0627\u0644\u0645\u0627\u0644\u064a\u0629\u061f',
      '\u0627\u062d\u0630\u0641 \u0622\u062e\u0631 \u0645\u0635\u0631\u0648\u0641',
      '\u0623\u0636\u0641 \u0627\u0633\u062a\u0642\u0637\u0627\u0639 50 \u0623\u0644\u0641 \u062a\u0623\u0645\u064a\u0646'
    ];
    let idx = 0;
    setInterval(function () {
      idx = (idx + 1) % cmds.length;
      vbText.style.opacity = '0';
      setTimeout(function () {
        vbText.textContent = cmds[idx];
        vbText.style.opacity = '1';
      }, 300);
    }, 3500);
    vbText.style.transition = 'opacity .3s ease';
  }

  /* ── Phone Time & Greeting ───────────────────── */
  function updatePhone() {
    var timeEl = document.getElementById('phoneTime');
    var greetEl = document.getElementById('appGreeting');
    var now = new Date();
    if (timeEl) {
      timeEl.textContent = now.getHours().toString().padStart(2, '0') + ':' + now.getMinutes().toString().padStart(2, '0');
    }
    if (greetEl) {
      var hr = now.getHours();
      greetEl.textContent = hr < 12 ? '\u0635\u0628\u0627\u062d \u0627\u0644\u062e\u064a\u0631 \u062d\u0633\u064a\u0646' : hr < 18 ? '\u0645\u0633\u0627\u0621 \u0627\u0644\u062e\u064a\u0631 \u062d\u0633\u064a\u0646' : '\u0645\u0633\u0627\u0621 \u0627\u0644\u0646\u0648\u0631 \u062d\u0633\u064a\u0646';
    }
  }
  updatePhone();
  setInterval(updatePhone, 30000);

  /* ── Navbar Scroll ───────────────────────────── */
  var nav = document.getElementById('nav');
  var scrollBtn = document.getElementById('scrollTop');
  function onScroll() {
    if (nav) nav.classList.toggle('scrolled', window.scrollY > 60);
    if (scrollBtn) scrollBtn.classList.toggle('visible', window.scrollY > 400);
  }
  window.addEventListener('scroll', onScroll, { passive: true });
  onScroll();

  /* ── Scroll-to-Top ───────────────────────────── */
  if (scrollBtn) {
    scrollBtn.addEventListener('click', function () { window.scrollTo({ top: 0, behavior: 'smooth' }); });
  }

  /* ── Mobile Menu ─────────────────────────────── */
  var burger = document.getElementById('burger');
  var mobileMenu = document.getElementById('mobileMenu');
  var menuOpen = false;
  function closeMobileMenu() {
    menuOpen = false;
    if (mobileMenu) {
      mobileMenu.classList.remove('open');
      setTimeout(function () { mobileMenu.style.display = 'none'; }, 350);
    }
  }
  if (burger && mobileMenu) {
    burger.addEventListener('click', function () {
      menuOpen = !menuOpen;
      if (menuOpen) {
        mobileMenu.style.display = 'block';
        requestAnimationFrame(function () { mobileMenu.classList.add('open'); });
      } else closeMobileMenu();
    });
    document.querySelectorAll('.mobile-link').forEach(function (l) { l.addEventListener('click', closeMobileMenu); });
    document.addEventListener('click', function (e) {
      if (menuOpen && !mobileMenu.contains(e.target) && !burger.contains(e.target)) closeMobileMenu();
    });
  }

  /* ── AOS (Animate On Scroll) ─────────────────── */
  var aosObs = new IntersectionObserver(function (entries) {
    entries.forEach(function (e) {
      if (e.isIntersecting) {
        var d = parseInt(e.target.getAttribute('data-aos-delay') || '0');
        setTimeout(function () { e.target.classList.add('aos-animate'); }, d);
        aosObs.unobserve(e.target);
      }
    });
  }, { threshold: 0.1, rootMargin: '0px 0px -40px 0px' });
  document.querySelectorAll('[data-aos]').forEach(function (el) { aosObs.observe(el); });

  /* ── Counter Animation ───────────────────────── */
  var counterEls = document.querySelectorAll('.counter[data-count]');
  function animateCounter(el) {
    var target = parseInt(el.dataset.count, 10);
    var isDecimal = el.dataset.decimal === 'true';
    var dur = 1800, startT = performance.now();
    function step(now) {
      var p = Math.min((now - startT) / dur, 1);
      var eased = 1 - Math.pow(1 - p, 3);
      var val = Math.round(eased * target);
      if (isDecimal) {
        el.textContent = (val / 10).toFixed(1) + ' \u2605';
      } else if (val >= 1000) {
        el.textContent = val.toLocaleString('ar');
      } else {
        el.textContent = val + '+';
      }
      if (p < 1) requestAnimationFrame(step);
    }
    requestAnimationFrame(step);
  }
  var cntObs = new IntersectionObserver(function (es) {
    es.forEach(function (e) { if (e.isIntersecting) { animateCounter(e.target); cntObs.unobserve(e.target); } });
  }, { threshold: 0.5 });
  counterEls.forEach(function (el) { cntObs.observe(el); });

  /* ── Chat Demo (Voice Section) ───────────────── */
  var chatWin = document.getElementById('chatWindow');
  function escapeHtml(t) {
    var d = document.createElement('div');
    d.textContent = t;
    return d.innerHTML;
  }
  document.querySelectorAll('.cmd-chip').forEach(function (chip) {
    chip.addEventListener('click', function () {
      var cmd = chip.dataset.cmd;
      var reply = chip.dataset.reply;
      if (!chatWin) return;
      var umsg = document.createElement('div');
      umsg.className = 'chat-msg user';
      umsg.innerHTML = '<div class="chat-av">\ud83c\udfa4</div><div class="chat-bubble">' + escapeHtml(cmd) + '</div>';
      chatWin.appendChild(umsg);
      chatWin.scrollTop = chatWin.scrollHeight;
      setTimeout(function () {
        var bmsg = document.createElement('div');
        bmsg.className = 'chat-msg bot';
        bmsg.innerHTML = '<div class="chat-av">\ud83d\udcb0</div><div class="chat-bubble">' + escapeHtml(reply) + '</div>';
        chatWin.appendChild(bmsg);
        chatWin.scrollTop = chatWin.scrollHeight;
      }, 800);
    });
  });

  /* ── Testimonial Slider ──────────────────────── */
  var track = document.getElementById('testiTrack');
  var slPrev = document.getElementById('slPrev');
  var slNext = document.getElementById('slNext');
  var slDots = document.getElementById('slDots');
  if (track && slPrev && slNext && slDots) {
    var page = 0;
    function getPerPage() { return window.innerWidth <= 680 ? 1 : window.innerWidth <= 960 ? 2 : 3; }
    var cards = track.querySelectorAll('.testi-card');
    var total = cards.length;
    function buildDots() {
      var pp = getPerPage();
      var pages = Math.ceil(total / pp);
      slDots.innerHTML = '';
      for (var i = 0; i < pages; i++) {
        var dot = document.createElement('span');
        dot.className = 'dot' + (i === page ? ' active' : '');
        (function (idx) { dot.addEventListener('click', function () { page = idx; slide(); }); })(i);
        slDots.appendChild(dot);
      }
    }
    function slide() {
      var pp = getPerPage();
      var pages = Math.ceil(total / pp);
      if (page >= pages) page = 0;
      if (page < 0) page = pages - 1;
      var cardW = cards[0].offsetWidth + 24;
      var isRTL = document.documentElement.dir === 'rtl';
      var offset = page * pp * cardW;
      track.style.transform = 'translateX(' + (isRTL ? offset : -offset) + 'px)';
      buildDots();
    }
    slPrev.addEventListener('click', function () { page--; slide(); });
    slNext.addEventListener('click', function () { page++; slide(); });
    buildDots();
    window.addEventListener('resize', function () { page = 0; slide(); });
    setInterval(function () { page++; slide(); }, 6000);
  }

  /* ── FAQ Accordion ───────────────────────────── */
  window.toggleFaq = function (btn) {
    var item = btn.closest('.faq-item');
    var isOpen = item.classList.contains('open');
    document.querySelectorAll('.faq-item.open').forEach(function (i) { i.classList.remove('open'); });
    if (!isOpen) item.classList.add('open');
  };

  /* ── Smooth Scroll ───────────────────────────── */
  document.querySelectorAll('a[href^="#"]').forEach(function (link) {
    link.addEventListener('click', function (e) {
      var id = link.getAttribute('href');
      if (id === '#') return;
      var target = document.querySelector(id);
      if (target) {
        e.preventDefault();
        window.scrollTo({ top: target.getBoundingClientRect().top + window.scrollY - 80, behavior: 'smooth' });
        if (menuOpen) closeMobileMenu();
      }
    });
  });

  /* ── Screenshot Cards ────────────────────────── */
  document.querySelectorAll('.screen-card').forEach(function (card) {
    card.addEventListener('click', function () {
      document.querySelectorAll('.screen-card').forEach(function (c) { c.classList.remove('active'); });
      card.classList.add('active');
    });
  });

  /* ── Live Demo ───────────────────────────────── */
  var demoBalance = 1750000;
  var demoTxs = [
    { icon: '\ud83c\udf54', label: '\u0645\u0637\u0639\u0645', amount: -25000 },
    { icon: '\u26fd', label: '\u0648\u0642\u0648\u062f', amount: -35000 },
    { icon: '\ud83d\udcb0', label: '\u0631\u0627\u062a\u0628', amount: 2500000 }
  ];
  function updateDemo() {
    var balEl = document.getElementById('demoBalance');
    var fillEl = document.getElementById('demoFill');
    var listEl = document.getElementById('demoTxList');
    if (balEl) balEl.textContent = demoBalance.toLocaleString('ar') + ' \u0639.\u062f';
    if (fillEl) fillEl.style.width = Math.max(10, Math.min(100, (demoBalance / 2500000) * 100)) + '%';
    if (listEl) {
      listEl.innerHTML = demoTxs.slice(-4).reverse().map(function (tx) {
        return '<div class="db-tx"><span>' + escapeHtml(tx.icon) + '</span><span>' + escapeHtml(tx.label) + '</span><span class="' + (tx.amount < 0 ? 'nv' : 'pv') + '">' + (tx.amount > 0 ? '+' : '') + tx.amount.toLocaleString('ar') + '</span></div>';
      }).join('');
    }
  }
  window.demoAddExpense = function () {
    var exps = [
      { icon: '\u2615', label: '\u0642\u0647\u0648\u0629', amount: -5000 },
      { icon: '\ud83d\uded2', label: '\u0628\u0642\u0627\u0644\u0629', amount: -75000 },
      { icon: '\ud83d\udcf1', label: '\u0627\u0634\u062a\u0631\u0627\u0643', amount: -30000 },
      { icon: '\ud83c\udfcb\ufe0f', label: '\u0646\u0627\u062f\u064a', amount: -50000 },
      { icon: '\ud83d\ude95', label: '\u062a\u0627\u0643\u0633\u064a', amount: -15000 }
    ];
    var tx = exps[Math.floor(Math.random() * exps.length)];
    demoBalance += tx.amount;
    demoTxs.push(tx);
    updateDemo();
    var b = document.getElementById('demoBalance');
    if (b) { b.style.transform = 'scale(1.12)'; setTimeout(function () { b.style.transform = ''; }, 200); }
  };
  window.demoAddIncome = function () {
    var incs = [
      { icon: '\ud83d\udcb5', label: '\u0645\u0643\u0627\u0641\u0623\u0629', amount: 250000 },
      { icon: '\ud83d\udcb0', label: '\u062f\u062e\u0644 \u0625\u0636\u0627\u0641\u064a', amount: 150000 },
      { icon: '\ud83c\udf81', label: '\u0647\u062f\u064a\u0629', amount: 100000 }
    ];
    var tx = incs[Math.floor(Math.random() * incs.length)];
    demoBalance += tx.amount;
    demoTxs.push(tx);
    updateDemo();
  };
  updateDemo();

  /* ── Newsletter Form ─────────────────────────── */
  window.handleNewsletter = function (e) {
    e.preventDefault();
    var form = document.getElementById('nlForm');
    var ok = document.getElementById('nlOk');
    if (form) form.style.display = 'none';
    if (ok) ok.style.display = 'block';
  };

  /* ── Contact Form ────────────────────────────── */
  window.handleContact = function (e) {
    e.preventDefault();
    var btn = e.target.querySelector('.contact-submit');
    var ok = document.getElementById('ctOk');
    if (btn) { btn.textContent = '\u062c\u0627\u0631\u064a \u0627\u0644\u0625\u0631\u0633\u0627\u0644...'; btn.disabled = true; }
    setTimeout(function () {
      if (btn) {
        btn.innerHTML = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M22 2L11 13"/><path d="M22 2L15 22l-4-9-9-4 20-7z"/></svg>\u0625\u0631\u0633\u0627\u0644';
        btn.disabled = false;
      }
      if (ok) { ok.style.display = 'block'; setTimeout(function () { ok.style.display = 'none'; }, 5000); }
      e.target.reset();
    }, 1200);
  };

  /* ── Dark Mode Toggle ────────────────────────── */
  var themeToggle = document.getElementById('themeToggle');
  if (themeToggle) {
    var saved = localStorage.getItem('flossk-theme');
    if (saved === 'dark') {
      document.body.classList.add('dark-mode');
      themeToggle.textContent = '\u2600\ufe0f';
    }
    themeToggle.addEventListener('click', function () {
      document.body.classList.toggle('dark-mode');
      var isDark = document.body.classList.contains('dark-mode');
      themeToggle.textContent = isDark ? '\u2600\ufe0f' : '\ud83c\udf19';
      localStorage.setItem('flossk-theme', isDark ? 'dark' : 'light');
    });
  }

  /* ── Financial Calculator ────────────────────── */
  window.updateCalc = function () {
    var salary = parseFloat(document.getElementById('calcSalary').value) || 0;
    var extra = parseFloat(document.getElementById('calcExtra').value) || 0;
    var rent = parseFloat(document.getElementById('calcRent').value) || 0;
    var bills = parseFloat(document.getElementById('calcBills').value) || 0;
    var other = parseFloat(document.getElementById('calcOther').value) || 0;

    var totalIncome = salary + extra;
    var totalExpense = rent + bills + other;
    var remain = totalIncome - totalExpense;
    var pct = totalIncome > 0 ? Math.round((totalExpense / totalIncome) * 100) : 0;

    document.getElementById('calcTotalIncome').textContent = totalIncome.toLocaleString('ar') + ' \u0639.\u062f';
    document.getElementById('calcTotalExpense').textContent = totalExpense.toLocaleString('ar') + ' \u0639.\u062f';

    var remainEl = document.getElementById('calcRemain');
    remainEl.textContent = remain.toLocaleString('ar') + ' \u0639.\u062f';
    remainEl.style.color = remain >= 0 ? 'var(--primary)' : '#dc2626';

    var fill = document.getElementById('calcFill');
    fill.style.width = Math.min(pct, 100) + '%';
    fill.style.background = pct > 80 ? '#dc2626' : pct > 60 ? 'var(--accent)' : 'var(--grad-primary)';

    document.getElementById('calcPercent').textContent = pct + '% \u0645\u064f\u0633\u062a\u062e\u062f\u0645';

    var adviceEl = document.getElementById('calcAdvice');
    if (totalIncome === 0) {
      adviceEl.textContent = '\u0623\u062f\u062e\u0644 \u062f\u062e\u0644\u0643 \u0644\u0646\u062d\u0633\u0628 \u0644\u0643...';
    } else if (pct <= 50) {
      adviceEl.textContent = '\ud83c\udf1f \u0645\u0645\u062a\u0627\u0632! \u0623\u0646\u062a \u062a\u0648\u0641\u0631 \u0623\u0643\u062b\u0631 \u0645\u0646 50% \u0645\u0646 \u062f\u062e\u0644\u0643. \u0627\u0633\u062a\u0645\u0631!';
    } else if (pct <= 70) {
      adviceEl.textContent = '\ud83d\udc4d \u062c\u064a\u062f! \u062d\u0627\u0648\u0644 \u062a\u0642\u0644\u064a\u0644 \u0627\u0644\u0645\u0635\u0627\u0631\u064a\u0641 \u0644\u062a\u0648\u0641\u0631 \u0623\u0643\u062b\u0631.';
    } else if (pct <= 90) {
      adviceEl.textContent = '\u26a0\ufe0f \u0627\u0646\u062a\u0628\u0647! \u0645\u0635\u0627\u0631\u064a\u0641\u0643 \u0639\u0627\u0644\u064a\u0629. \u062d\u0645\u0651\u0644 \u0641\u0644\u0648\u0633\u0643 \u0644\u062a\u062a\u0628\u0639\u0647\u0627 \u0628\u062f\u0642\u0629.';
    } else {
      adviceEl.textContent = '\ud83d\udea8 \u062e\u0637\u0631! \u0645\u0635\u0627\u0631\u064a\u0641\u0643 \u062a\u062a\u062c\u0627\u0648\u0632 \u062f\u062e\u0644\u0643. \u0631\u0627\u062c\u0639 \u0645\u064a\u0632\u0627\u0646\u064a\u062a\u0643 \u0641\u0648\u0631\u0627\u064b!';
    }
  };

  /* ── Floating Assistant Chat Widget ──────────── */
  var floatBtn = document.getElementById('floatAssistantBtn');
  var floatChat = document.getElementById('floatChat');
  var floatClose = document.getElementById('floatChatClose');
  var floatBody = document.getElementById('floatChatBody');
  var floatInput = document.getElementById('floatChatInput');
  var floatSend = document.getElementById('floatChatSend');

  var assistantResponses = {
    '\u0645\u0631\u062d\u0628\u0627': '\u0623\u0647\u0644\u0627\u064b! \ud83d\udc4b \u0643\u064a\u0641 \u0623\u0642\u062f\u0631 \u0623\u0633\u0627\u0639\u062f\u0643\u061f \u062c\u0631\u0651\u0628 \u0627\u0644\u0623\u0648\u0627\u0645\u0631 \u0627\u0644\u0635\u0648\u062a\u064a\u0629 \u0641\u064a \u0627\u0644\u062a\u0637\u0628\u064a\u0642!',
    '\u0645\u0633\u0627\u0639\u062f\u0629': '\u0623\u0633\u062a\u0637\u064a\u0639 \u0645\u0633\u0627\u0639\u062f\u062a\u0643 \u0628:\n\u2022 \u0625\u0636\u0627\u0641\u0629 \u0645\u0635\u0627\u0631\u064a\u0641 \u0648\u062f\u062e\u0644\n\u2022 \u0639\u0631\u0636 \u0627\u0644\u0631\u0635\u064a\u062f \u0648\u0627\u0644\u062a\u0642\u0627\u0631\u064a\u0631\n\u2022 \u0625\u062f\u0627\u0631\u0629 \u0627\u0644\u0645\u062d\u0627\u0641\u0638 \u0648\u0627\u0644\u062f\u064a\u0648\u0646\n\u2022 \u0646\u0635\u0627\u0626\u062d \u0645\u0627\u0644\u064a\u0629 \u0630\u0643\u064a\u0629',
    '\u0623\u0636\u0641 \u0645\u0635\u0631\u0648\u0641': '\u2705 \u062a\u0645 \u0625\u0636\u0627\u0641\u0629 \u0645\u0635\u0631\u0648\u0641 25,000 \u0639.\u062f \u0641\u0626\u0629 \u0637\u0639\u0627\u0645 \ud83c\udf54\n\u0644\u062a\u062c\u0631\u0628\u0629 \u0647\u0630\u0627 \u0627\u0644\u0623\u0645\u0631 \u0641\u0639\u0644\u064a\u0627\u064b\u060c \u062d\u0645\u0651\u0644 \u0627\u0644\u062a\u0637\u0628\u064a\u0642!',
    '\u0643\u0645 \u0631\u0635\u064a\u062f\u064a': '\ud83d\udcb0 \u0631\u0635\u064a\u062f\u0643 \u0627\u0644\u0645\u062a\u0628\u0642\u064a: 1,750,000 \u0639.\u062f\n\u0627\u0644\u062f\u062e\u0644: 2,500,000 | \u0627\u0644\u0645\u0635\u0627\u0631\u064a\u0641: 750,000',
    '\u0646\u0635\u064a\u062d\u0629': '\ud83d\udca1 \u0646\u0635\u064a\u062d\u0629 \u0645\u0627\u0644\u064a\u0629: \u062d\u0627\u0648\u0644 \u0627\u062f\u062e\u0627\u0631 20% \u0645\u0646 \u0631\u0627\u062a\u0628\u0643 \u0643\u0644 \u0634\u0647\u0631. \u0627\u0628\u062f\u0623 \u0628\u0645\u0628\u0644\u063a \u0635\u063a\u064a\u0631 \u0648\u0632\u064a\u062f \u062a\u062f\u0631\u064a\u062c\u064a\u0627\u064b!',
    '\u0623\u0636\u0641 \u062f\u062e\u0644': '\u2705 \u062a\u0645 \u0625\u0636\u0627\u0641\u0629 \u062f\u062e\u0644 \u062c\u062f\u064a\u062f: \u0631\u0627\u062a\u0628 1,000,000 \u0639.\u062f\n\u062d\u0645\u0651\u0644 \u0641\u0644\u0648\u0633\u0643 \u0644\u062a\u062a\u0628\u0639 \u062f\u062e\u0644\u0643 \u0627\u0644\u0641\u0639\u0644\u064a!',
    '\u0635\u062d\u0629 \u0645\u0627\u0644\u064a\u0629': '\u2764\ufe0f \u0635\u062d\u062a\u0643 \u0627\u0644\u0645\u0627\u0644\u064a\u0629: 78/100 \u062c\u064a\u062f\u0629!\n\u0627\u0634\u062a\u0631\u0643 \u0628\u0627\u0644\u062a\u0637\u0628\u064a\u0642 \u0644\u062a\u062d\u0633\u064a\u0646 \u062f\u0631\u062c\u062a\u0643 \ud83d\udcc8'
  };

  function getAssistantReply(text) {
    var lower = text.trim().toLowerCase();
    for (var key in assistantResponses) {
      if (lower.indexOf(key) !== -1) return assistantResponses[key];
    }
    return '\ud83e\udd14 \u0623\u0641\u0647\u0645 \u0623\u0648\u0627\u0645\u0631 \u0645\u062b\u0644: "\u0623\u0636\u0641 \u0645\u0635\u0631\u0648\u0641"\u060c "\u0643\u0645 \u0631\u0635\u064a\u062f\u064a"\u060c "\u0646\u0635\u064a\u062d\u0629"\u060c "\u0645\u0633\u0627\u0639\u062f\u0629"\n\u062d\u0645\u0651\u0644 \u0627\u0644\u062a\u0637\u0628\u064a\u0642 \u0644\u062a\u062c\u0631\u0628\u0629 80+ \u0623\u0645\u0631 \u0635\u0648\u062a\u064a \ud83c\udfa4';
  }

  function addFloatMsg(text, isUser) {
    if (!floatBody) return;
    var div = document.createElement('div');
    div.className = 'fcm ' + (isUser ? 'user' : 'bot');
    div.textContent = text;
    floatBody.appendChild(div);
    floatBody.scrollTop = floatBody.scrollHeight;
  }

  function sendFloatMessage() {
    if (!floatInput) return;
    var text = floatInput.value.trim();
    if (!text) return;
    floatInput.value = '';
    addFloatMsg(text, true);
    setTimeout(function () {
      addFloatMsg(getAssistantReply(text), false);
    }, 600);
  }

  if (floatBtn && floatChat) {
    floatBtn.addEventListener('click', function () {
      floatChat.classList.toggle('open');
    });
    if (floatClose) {
      floatClose.addEventListener('click', function () {
        floatChat.classList.remove('open');
      });
    }
    if (floatSend) {
      floatSend.addEventListener('click', sendFloatMessage);
    }
    if (floatInput) {
      floatInput.addEventListener('keypress', function (e) {
        if (e.key === 'Enter') sendFloatMessage();
      });
    }
  }

  /* ═══════════════════════════════════════════════
     3D Motion Graphics & Interactive Animations
  ═══════════════════════════════════════════════ */

  /* ── 3D Mouse-Tracking Tilt on Feature Cards ── */
  var tiltCards = document.querySelectorAll('.feature-card, .price-card, .testi-card, .cc, .vi-card');
  var isMobile = window.innerWidth <= 768;

  if (!isMobile) {
    tiltCards.forEach(function (card) {
      card.addEventListener('mousemove', function (e) {
        var rect = card.getBoundingClientRect();
        var x = e.clientX - rect.left;
        var y = e.clientY - rect.top;
        var centerX = rect.width / 2;
        var centerY = rect.height / 2;
        var rotateX = ((y - centerY) / centerY) * -8;
        var rotateY = ((x - centerX) / centerX) * 8;
        card.style.transform = 'perspective(800px) rotateX(' + rotateX + 'deg) rotateY(' + rotateY + 'deg) translateY(-8px) scale(1.02)';
      });
      card.addEventListener('mouseleave', function () {
        card.style.transform = '';
      });
    });
  }

  /* ── Parallax Floating Shapes on Scroll ── */
  var floatingShapeContainers = document.querySelectorAll('.floating-shapes');
  var ticking = false;

  function updateParallax() {
    var scrollY = window.scrollY;
    floatingShapeContainers.forEach(function (container) {
      var rect = container.parentElement.getBoundingClientRect();
      if (rect.top < window.innerHeight && rect.bottom > 0) {
        var progress = (window.innerHeight - rect.top) / (window.innerHeight + rect.height);
        var shapes = container.querySelectorAll('.f-shape');
        shapes.forEach(function (shape, i) {
          var speed = (i % 3 + 1) * 15;
          var direction = i % 2 === 0 ? 1 : -1;
          var translateY = (progress - 0.5) * speed * direction;
          var translateX = (progress - 0.5) * (speed * 0.3) * -direction;
          shape.style.transform = shape.style.transform.replace(/translate\([^)]*\)/g, '') + ' translate(' + translateX + 'px,' + translateY + 'px)';
        });
      }
    });
    ticking = false;
  }

  window.addEventListener('scroll', function () {
    if (!ticking) {
      requestAnimationFrame(updateParallax);
      ticking = true;
    }
  }, { passive: true });

  /* ── 3D Perspective Scroll on Hero Phone ── */
  var heroPhone = document.querySelector('.phone-body');
  if (heroPhone && !isMobile) {
    window.addEventListener('mousemove', function (e) {
      var x = (e.clientX / window.innerWidth - 0.5) * 2;
      var y = (e.clientY / window.innerHeight - 0.5) * 2;
      heroPhone.style.transform = 'rotateY(' + (x * 8) + 'deg) rotateX(' + (-y * 5) + 'deg) translateY(' + (Math.sin(Date.now() / 800) * 8) + 'px)';
    });
  }

  /* ── Staggered 3D Entrance for Feature Cards ── */
  var cardObserver = new IntersectionObserver(function (entries) {
    entries.forEach(function (entry) {
      if (entry.isIntersecting) {
        var cards = entry.target.querySelectorAll('.feature-card, .price-card, .testi-card, .step, .cl-item, .trust-item');
        cards.forEach(function (card, index) {
          setTimeout(function () {
            card.style.opacity = '1';
            card.style.transform = 'perspective(800px) rotateY(0) translateX(0)';
          }, index * 100);
        });
        cardObserver.unobserve(entry.target);
      }
    });
  }, { threshold: 0.15 });

  // Apply initial hidden state & observe grid containers
  var gridContainers = document.querySelectorAll('.features__grid, .pricing-grid, .steps, .changelog-timeline, .trust-bar__inner');
  gridContainers.forEach(function (grid) {
    var items = grid.querySelectorAll('.feature-card, .price-card, .step, .cl-item, .trust-item');
    items.forEach(function (item) {
      item.style.opacity = '0';
      item.style.transform = 'perspective(800px) rotateY(-15deg) translateX(-30px)';
      item.style.transition = 'all .6s cubic-bezier(.4,0,.2,1)';
    });
    cardObserver.observe(grid);
  });

  /* ── Animated SVG Draw-on-Scroll ── */
  var svgObserver = new IntersectionObserver(function (entries) {
    entries.forEach(function (entry) {
      if (entry.isIntersecting) {
        var paths = entry.target.querySelectorAll('.draw-path');
        paths.forEach(function (path, i) {
          setTimeout(function () {
            path.style.strokeDashoffset = '0';
          }, i * 300);
        });
        svgObserver.unobserve(entry.target);
      }
    });
  }, { threshold: 0.3 });

  document.querySelectorAll('.illust-svg').forEach(function (svg) {
    svgObserver.observe(svg);
  });

  /* ── Ripple Effect on Buttons ── */
  document.querySelectorAll('.btn--primary, .store-btn').forEach(function (btn) {
    btn.addEventListener('click', function (e) {
      var ripple = document.createElement('span');
      ripple.style.cssText = 'position:absolute;border-radius:50%;background:rgba(255,255,255,.3);transform:scale(0);animation:rippleBtn .6s ease-out;pointer-events:none;';
      var rect = btn.getBoundingClientRect();
      var size = Math.max(rect.width, rect.height);
      ripple.style.width = ripple.style.height = size + 'px';
      ripple.style.left = (e.clientX - rect.left - size / 2) + 'px';
      ripple.style.top = (e.clientY - rect.top - size / 2) + 'px';
      btn.style.position = 'relative';
      btn.style.overflow = 'hidden';
      btn.appendChild(ripple);
      setTimeout(function () { ripple.remove(); }, 600);
    });
  });

  /* ── Add ripple animation ── */
  var rippleStyle = document.createElement('style');
  rippleStyle.textContent = '@keyframes rippleBtn{to{transform:scale(4);opacity:0}}';
  document.head.appendChild(rippleStyle);

  /* ── Mouse Glow Effect on Voice Section ── */
  var voiceSection = document.querySelector('.voice-section');
  if (voiceSection && !isMobile) {
    voiceSection.addEventListener('mousemove', function (e) {
      var rect = voiceSection.getBoundingClientRect();
      var x = e.clientX - rect.left;
      var y = e.clientY - rect.top;
      voiceSection.style.setProperty('--glow-x', x + 'px');
      voiceSection.style.setProperty('--glow-y', y + 'px');
      var bg = voiceSection.querySelector('.voice-bg');
      if (bg) {
        bg.style.background = 'radial-gradient(600px circle at ' + x + 'px ' + y + 'px, rgba(0,122,51,.15), transparent 40%), var(--grad-hero)';
      }
    });
  }

  /* ── Counter Spin on Section Badge Icons ── */
  var badgeObserver = new IntersectionObserver(function (entries) {
    entries.forEach(function (entry) {
      if (entry.isIntersecting) {
        entry.target.style.animation = 'none';
        entry.target.offsetHeight;
        entry.target.style.animation = '';
        badgeObserver.unobserve(entry.target);
      }
    });
  }, { threshold: 0.5 });

  document.querySelectorAll('.section-badge').forEach(function (badge) {
    badgeObserver.observe(badge);
  });

  /* ── 3D Tilt on Comparison Table Rows ── */
  if (!isMobile) {
    document.querySelectorAll('.comp-table tbody tr').forEach(function (row) {
      row.style.transition = 'all .3s ease';
      row.addEventListener('mouseenter', function () {
        row.style.transform = 'scale(1.02) translateX(-4px)';
        row.style.boxShadow = '0 4px 16px rgba(0,122,51,.1)';
      });
      row.addEventListener('mouseleave', function () {
        row.style.transform = '';
        row.style.boxShadow = '';
      });
    });
  }

  /* ── Resize Listener for Mobile Detection ── */
  window.addEventListener('resize', function () {
    isMobile = window.innerWidth <= 768;
  });

})();

