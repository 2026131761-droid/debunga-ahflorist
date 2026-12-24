(function () {
  // Words that make a password weak, even when it is long
  var COMMON = ['password', 'passw0rd', '123456', '12345678', 'qwerty', 'abcdef',
                'abc123', 'letmein', 'iloveyou', 'admin', 'welcome', '111111',
                '000000', 'florist'];

  // Small stylesheet, injected once (so no change is needed in style.css)
  var css =
    '.pwm{display:none;font-family:inherit}' +
    '.pwm.show{display:block}' +
    '.pwm-bars{display:flex;gap:4px}' +
    '.pwm-bars i{flex:1;height:5px;border-radius:3px;background:rgba(128,128,128,.3);transition:background .2s}' +
    '.pwm-msg{font-size:12px;line-height:1.4;margin-top:6px;text-align:left}' +
    '.pwm.lv-short .pwm-bars i:nth-child(1),.pwm.lv-weak .pwm-bars i:nth-child(1){background:#d9534f}' +
    '.pwm.lv-medium .pwm-bars i:nth-child(-n+2){background:#e0a030}' +
    '.pwm.lv-strong .pwm-bars i{background:#3f9f5f}' +
    '.pwm.lv-short .pwm-msg,.pwm.lv-weak .pwm-msg{color:#b3302c}' +
    '.pwm.lv-medium .pwm-msg{color:#8a5a00}' +
    '.pwm.lv-strong .pwm-msg{color:#2e7d46}' +
    '.pwm.dark.lv-short .pwm-msg,.pwm.dark.lv-weak .pwm-msg{color:#ff9d96}' +
    '.pwm.dark.lv-medium .pwm-msg{color:#f3c76b}' +
    '.pwm.dark.lv-strong .pwm-msg{color:#8fdca7}';
  var styleEl = document.createElement('style');
  styleEl.textContent = css;
  document.head.appendChild(styleEl);

  function listText(arr) {
    if (arr.length === 1) return arr[0];
    return arr.slice(0, -1).join(', ') + ' and ' + arr[arr.length - 1];
  }

  function missingTypes(pw) {
    var m = [];
    if (!/[a-z]/.test(pw)) m.push('lowercase letters');
    if (!/[A-Z]/.test(pw)) m.push('uppercase letters');
    if (!/\d/.test(pw)) m.push('numbers');
    if (!/[^A-Za-z0-9]/.test(pw)) m.push('symbols');
    return m;
  }

  function evaluate(pw, min) {
    var len = pw.length;
    if (len < min) {
      return { level: 'short',
               text: 'Too short. Use at least ' + min + ' characters (' + (min - len) + ' more needed).' };
    }

    var missing = missingTypes(pw);
    var types = 4 - missing.length;
    var lower = pw.toLowerCase();

    var common = false;
    for (var i = 0; i < COMMON.length; i++) {
      if (lower.indexOf(COMMON[i]) !== -1) { common = true; break; }
    }
    var repeated = /^(.)\1+$/.test(pw);          // e.g. "aaaaaaaa"

    var score = 0;
    if (len >= 8) score++;
    if (len >= 12) score++;
    score += types - 1;                          // variety: 0 to 3

    var tip = missing.length ? ' Try adding ' + listText(missing) + '.' : ' Try making it longer.';

    if (common || repeated) {
      return { level: 'weak', text: 'Weak password. It is easy to guess, so avoid common words and patterns.' };
    }
    if (score <= 1) {
      return { level: 'weak', text: 'Weak password.' + tip };
    }
    if (score <= 3) {
      return { level: 'medium',
               text: 'Medium strength.' + (missing.length ? ' Add ' + listText(missing) + ' to make it stronger.'
                                                          : ' Make it longer for extra strength.') };
    }
    return { level: 'strong', text: 'Strong password.' };
  }

  function attach(input) {
    var min = parseInt(input.getAttribute('data-min'), 10) || 6;
    var base = 'pwm' + (input.getAttribute('data-strength') === 'dark' ? ' dark' : '');

    var target = input.closest('.pw-wrap') || input;   // sits below the eye-icon wrapper if there is one
    var box = document.createElement('div');
    box.className = base;
    box.setAttribute('role', 'status');
    box.setAttribute('aria-live', 'polite');
    box.innerHTML = '<div class="pwm-bars"><i></i><i></i><i></i></div><div class="pwm-msg"></div>';
    var msg = box.querySelector('.pwm-msg');

    // Keep the same spacing the field had before
    var mb = parseFloat(window.getComputedStyle(target).marginBottom) || 0;
    box.style.marginTop = (6 - mb) + 'px';
    if (mb) box.style.marginBottom = mb + 'px';

    target.parentNode.insertBefore(box, target.nextSibling);

    function update() {
      var pw = input.value;
      if (!pw) { box.className = base; return; }      // empty: hide the meter
      var r = evaluate(pw, min);
      box.className = base + ' show lv-' + r.level;
      msg.textContent = r.text;
    }
    input.addEventListener('input', update);
    update();
  }

  var inputs = document.querySelectorAll('input[data-strength]');
  for (var i = 0; i < inputs.length; i++) attach(inputs[i]);
})();