# Makes docs/demo/nest-quest-demo.webm: a short, punchy 1080p video built from the
# screenshots and the `video: true` entries in docs/demo/captions.yml. It is drawn
# on a canvas and recorded by Chrome itself (MediaRecorder), so no video tools are
# needed. Takes about 40 seconds in real time.
#   ruby script/demo/record.rb
require "selenium-webdriver"
require "base64"
require "json"
require "yaml"
require "tmpdir"

ROOT = File.expand_path("../../docs/demo", __dir__)
captions = YAML.load_file(File.join(ROOT, "captions.yml")).select { |c| c["video"] }
slides = captions.map do |c|
  data = Base64.strict_encode64(File.binread(File.join(ROOT, "screens", "#{c['file']}.png")))
  { short: c["short"], line: c["line"], image: "data:image/png;base64,#{data}" }
end

icon = "data:image/png;base64,#{Base64.strict_encode64(File.binread(File.expand_path('../../public/icon.png', __dir__)))}"

html = <<~HTML
  <!doctype html><meta charset="utf-8">
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Quicksand:wght@500;600;700&family=Nunito:wght@600;700&display=swap">
  <body style="margin:0;background:#0e3441">
  <canvas id="c" width="1920" height="1080"></canvas>
  <script>
    const slides = #{JSON.generate(slides)};
    const ICON = '#{icon}';
    const W = 1920, H = 1080;
    const TITLE = 2.8, HOOK = 3.2, INTRO = TITLE + HOOK, EACH = 3.3, OUTRO = 3.8;
    const INK = '#0e3441', AQUA = '#19d3e3', DEEP = '#0a6a80', CORAL = '#ff6b57', CREAM = '#fffdf9', SUN = '#ffc93c';
    const DISPLAY = 'Quicksand, ui-rounded, "Avenir Next", system-ui, sans-serif';
    const BODY = 'Nunito, ui-rounded, "Avenir Next", system-ui, sans-serif';
    const c = document.getElementById('c'), ctx = c.getContext('2d');
    const images = slides.map(s => { const i = new Image(); i.src = s.image; return i; });
    const icon = new Image(); icon.src = ICON;

    const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
    const easeOut = t => 1 - Math.pow(1 - clamp(t), 3);
    const easeBack = t => { t = clamp(t); const k = 1.7; return 1 + (k + 1) * Math.pow(t - 1, 3) + k * Math.pow(t - 1, 2); };

    function roundRect(x, y, w, h, r) {
      ctx.beginPath(); ctx.moveTo(x + r, y); ctx.arcTo(x + w, y, x + w, y + h, r); ctx.arcTo(x + w, y + h, x, y + h, r);
      ctx.arcTo(x, y + h, x, y, r); ctx.arcTo(x, y, x + w, y, r); ctx.closePath();
    }
    function wrapLines(text, maxWidth) {
      const words = text.split(' '), lines = []; let line = '';
      for (const w of words) { const t = line ? line + ' ' + w : w; if (ctx.measureText(t).width > maxWidth && line) { lines.push(line); line = w; } else line = t; }
      lines.push(line); return lines;
    }
    function bg(color) { ctx.fillStyle = color; ctx.fillRect(0, 0, W, H); }
    function burst(cx, cy, t, color) {
      // a few sparks that fly out and fade: pure decoration, kept small
      ctx.save(); ctx.fillStyle = color;
      for (let i = 0; i < 10; i++) {
        const a = i * (Math.PI * 2 / 10) + 0.3, d = 40 + 260 * easeOut(t), s = 14 * (1 - clamp(t));
        ctx.globalAlpha = 1 - clamp(t); ctx.beginPath(); ctx.arc(cx + Math.cos(a) * d, cy + Math.sin(a) * d, s, 0, 7); ctx.fill();
      }
      ctx.restore();
    }

    // Title card: the app icon pops in, then the name and tagline.
    function title(t) {
      bg(CREAM);
      ctx.fillStyle = AQUA; ctx.fillRect(0, 0, W, 18);
      const p = easeBack(t / 0.6), s = 0.6 + 0.4 * p, size = 300;
      ctx.save(); ctx.translate(W / 2, 330); ctx.scale(s, s); ctx.globalAlpha = clamp(t / 0.25);
      ctx.shadowColor = 'rgba(6, 42, 51, 0.35)'; ctx.shadowBlur = 40; ctx.shadowOffsetY = 16;
      roundRect(-size / 2, -size / 2, size, size, 70); ctx.save(); ctx.clip(); ctx.drawImage(icon, -size / 2, -size / 2, size, size); ctx.restore(); ctx.restore();
      const n = easeOut((t - 0.5) / 0.5);
      ctx.save(); ctx.globalAlpha = clamp((t - 0.5) / 0.4); ctx.translate(0, (1 - n) * 40);
      ctx.font = '700 190px ' + DISPLAY; ctx.textAlign = 'left';
      const a = 'Nest ', b = 'Quest', wa = ctx.measureText(a).width, wb = ctx.measureText(b).width, x0 = (W - wa - wb) / 2;
      ctx.fillStyle = INK; ctx.fillText(a, x0, 690); ctx.fillStyle = DEEP; ctx.fillText(b, x0 + wa, 690); ctx.restore();
      ctx.save(); ctx.globalAlpha = clamp((t - 1.2) / 0.5); ctx.textAlign = 'center';
      ctx.fillStyle = INK; ctx.font = '700 64px ' + BODY; ctx.fillText('Defeat chaos. Build calm.', W / 2, 800); ctx.restore();
      ctx.textAlign = 'left';
    }

    function intro(t) {
      bg(INK);
      ctx.textAlign = 'center';
      const a = easeBack(t / 0.5);
      ctx.save(); ctx.translate(W / 2, 470); ctx.scale(0.8 + 0.2 * a, 0.8 + 0.2 * a); ctx.globalAlpha = clamp(t / 0.3);
      ctx.fillStyle = CREAM; ctx.font = '700 132px ' + DISPLAY; ctx.fillText('Starting is the hard part.', 0, 0); ctx.restore();
      const b = easeOut((t - 1.3) / 0.5);
      ctx.save(); ctx.globalAlpha = clamp((t - 1.3) / 0.4); ctx.translate(0, (1 - b) * 30);
      ctx.fillStyle = AQUA; ctx.font = '700 84px ' + DISPLAY; ctx.fillText('So we made it a game.', W / 2, 640); ctx.restore();
      ctx.textAlign = 'left';
    }

    function slide(i, t) {
      const s = slides[i], img = images[i];
      const flip = i % 2 === 1;
      bg(i % 2 === 0 ? CREAM : '#e9fbfd');
      // colour block behind the phone, sliding in
      const bx = flip ? W - 760 : 0, enter = easeOut(t / 0.45);
      ctx.fillStyle = AQUA; ctx.globalAlpha = 0.95;
      ctx.beginPath();
      const edge = flip ? bx + (1 - enter) * 760 : 760 * enter;
      if (!flip) { ctx.moveTo(0, 0); ctx.lineTo(edge + 70, 0); ctx.lineTo(edge - 70, H); ctx.lineTo(0, H); }
      else { ctx.moveTo(W, 0); ctx.lineTo(W - (760 * enter) - 70, 0); ctx.lineTo(W - (760 * enter) + 70, H); ctx.lineTo(W, H); }
      ctx.closePath(); ctx.fill(); ctx.globalAlpha = 1;

      // phone: pops up with a little bounce
      const ph = 940, pw = ph * img.naturalWidth / img.naturalHeight;
      const px = flip ? W - 380 - pw / 2 : 380 - pw / 2;
      const p = easeBack((t - 0.1) / 0.55), py = (H - ph) / 2 + (1 - p) * 240;
      ctx.save(); ctx.globalAlpha = clamp((t - 0.05) / 0.2);
      ctx.shadowColor = 'rgba(6, 42, 51, 0.45)'; ctx.shadowBlur = 50; ctx.shadowOffsetY = 20;
      ctx.fillStyle = '#fff'; roundRect(px - 10, py - 10, pw + 20, ph + 20, 52); ctx.fill(); ctx.restore();
      ctx.save(); roundRect(px, py, pw, ph, 44); ctx.clip();
      ctx.imageSmoothingEnabled = true; ctx.imageSmoothingQuality = 'high';
      ctx.drawImage(img, px, py, pw, ph); ctx.restore();

      // words: headline pops, line follows
      const tx = flip ? 130 : 900, headW = 800, lineW = 760;
      const h = easeOut((t - 0.25) / 0.45), l = easeOut((t - 0.6) / 0.45);
      ctx.fillStyle = INK; ctx.font = '700 112px ' + DISPLAY;
      const lines = wrapLines(s.short, headW);
      ctx.save(); ctx.globalAlpha = clamp((t - 0.25) / 0.3); ctx.translate(0, (1 - h) * 50);
      lines.forEach((ln, k) => ctx.fillText(ln, tx, 440 + k * 124));
      ctx.restore();
      const after = 440 + lines.length * 124 + 20;
      ctx.fillStyle = DEEP; ctx.font = '700 46px ' + BODY;
      ctx.save(); ctx.globalAlpha = clamp((t - 0.6) / 0.35); ctx.translate(0, (1 - l) * 30);
      wrapLines(s.line, lineW).forEach((ln, k) => ctx.fillText(ln, tx, after + k * 62));
      ctx.restore();
      if (t > 0.3 && t < 1.2) burst(flip ? W - 380 : 380, 300, (t - 0.3) / 0.9, SUN);
    }

    function outro(t) {
      bg(AQUA);
      ctx.textAlign = 'center';
      const a = easeBack(t / 0.5), b = easeOut((t - 0.9) / 0.5);
      ctx.save(); ctx.translate(W / 2, 430); ctx.scale(0.85 + 0.15 * a, 0.85 + 0.15 * a); ctx.globalAlpha = clamp(t / 0.3);
      ctx.fillStyle = INK; ctx.font = '700 150px ' + DISPLAY; ctx.fillText('Open Today.', 0, 0); ctx.restore();
      ctx.save(); ctx.globalAlpha = clamp((t - 0.7) / 0.4); ctx.translate(0, (1 - b) * 30);
      ctx.fillStyle = INK; ctx.font = '700 150px ' + DISPLAY; ctx.fillText('Start with 2 minutes.', W / 2, 610); ctx.restore();
      ctx.save(); ctx.globalAlpha = clamp((t - 1.6) / 0.5);
      ctx.fillStyle = '#062a33'; ctx.font = '700 52px ' + BODY; ctx.fillText('Nothing resets. Nothing is lost.', W / 2, 760); ctx.restore();
      ctx.save(); ctx.globalAlpha = clamp((t - 2.2) / 0.5);
      ctx.fillStyle = CREAM; ctx.font = '700 92px ' + DISPLAY; ctx.fillText('Nest Quest', W / 2, 930); ctx.restore();
      ctx.textAlign = 'left';
    }

    async function record() {
      try { await Promise.all([document.fonts.load('700 100px Quicksand'), document.fonts.load('700 40px Nunito')]); } catch (e) {}
      await Promise.all([...images, icon].map(i => i.decode()));
      const stream = c.captureStream(30);
      const rec = new MediaRecorder(stream, { mimeType: 'video/webm;codecs=vp9', videoBitsPerSecond: 6000000 });
      const chunks = []; rec.ondataavailable = e => e.data.size && chunks.push(e.data);
      rec.start(1000);
      const total = INTRO + slides.length * EACH + OUTRO, t0 = performance.now();
      await new Promise(done => {
        (function frame() {
          const t = (performance.now() - t0) / 1000;
          if (t >= total) return done();
          if (t < TITLE) title(t);
          else if (t < INTRO) intro(t - TITLE);
          else if (t >= total - OUTRO) outro(t - (total - OUTRO));
          else { const rel = t - INTRO, i = Math.min(slides.length - 1, Math.floor(rel / EACH)); slide(i, rel - i * EACH); }
          // thin progress bar along the bottom
          ctx.fillStyle = CORAL; ctx.fillRect(0, H - 10, W * clamp(t / total), 10);
          requestAnimationFrame(frame);
        })();
      });
      rec.stop(); await new Promise(r => rec.onstop = r);
      const blob = new Blob(chunks, { type: 'video/webm' });
      window.__video = await new Promise(r => { const fr = new FileReader(); fr.onload = () => r(fr.result.split(',')[1]); fr.readAsDataURL(blob); });
      window.__done = true;
    }
    record().catch(e => { window.__error = String(e); window.__done = true; });
  </script>
HTML

page = File.join(Dir.tmpdir, "nest-quest-demo-slides.html")
File.write(page, html)

opts = Selenium::WebDriver::Chrome::Options.new
%w[--headless=new --no-sandbox --disable-gpu --window-size=1920,1080].each { |a| opts.add_argument(a) }
d = Selenium::WebDriver.for(:chrome, options: opts)
d.manage.timeouts.script_timeout = 300
begin
  d.navigate.to "file://#{page}"
  Selenium::WebDriver::Wait.new(timeout: 240, interval: 2).until { d.execute_script("return window.__done === true") }
  error = d.execute_script("return window.__error || null")
  abort "recording failed: #{error}" if error
  size = d.execute_script("return window.__video.length")
  out = +""
  (0...size).step(1_000_000) { |i| out << d.execute_script("return window.__video.substring(arguments[0], arguments[0] + 1000000)", i) }
  File.binwrite(File.join(ROOT, "nest-quest-demo.webm"), Base64.decode64(out))
  puts "wrote docs/demo/nest-quest-demo.webm (#{(File.size(File.join(ROOT, 'nest-quest-demo.webm')) / 1024.0 / 1024).round(1)} MB)"
ensure
  d.quit
  File.delete(page) if File.exist?(page)
end
