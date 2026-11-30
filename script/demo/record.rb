# Makes docs/demo/nest-quest-demo.webm: a slideshow of the screenshots with the
# captions, recorded by Chrome itself (canvas + MediaRecorder), so no video tools
# are needed. Takes about a minute and a half in real time.
#   ruby script/demo/record.rb
require "selenium-webdriver"
require "base64"
require "json"
require "yaml"
require "tmpdir"

ROOT = File.expand_path("../../docs/demo", __dir__)
captions = YAML.load_file(File.join(ROOT, "captions.yml"))
slides = captions.map do |c|
  data = Base64.strict_encode64(File.binread(File.join(ROOT, "screens", "#{c['file']}.png")))
  { title: c["title"], text: c["text"], image: "data:image/png;base64,#{data}" }
end

html = <<~HTML
  <!doctype html><meta charset="utf-8"><body style="margin:0;background:#fffdf9">
  <canvas id="c" width="1280" height="720"></canvas>
  <script>
    const slides = #{JSON.generate(slides)};
    const SECONDS = 5.5, FADE = 0.5, INTRO = 3.5, OUTRO = 4;
    const ctx = document.getElementById('c').getContext('2d');
    const W = 1280, H = 720, FONT = 'ui-rounded, "Avenir Next", "Helvetica Neue", sans-serif';
    const images = slides.map(s => { const i = new Image(); i.src = s.image; return i; });

    function wrap(text, x, y, maxWidth, lineHeight) {
      const words = text.split(' '); let line = '';
      for (const w of words) {
        const test = line ? line + ' ' + w : w;
        if (ctx.measureText(test).width > maxWidth && line) { ctx.fillText(line, x, y); line = w; y += lineHeight; }
        else line = test;
      }
      ctx.fillText(line, x, y);
    }
    function background() { ctx.fillStyle = '#fffdf9'; ctx.fillRect(0, 0, W, H); ctx.fillStyle = '#19d3e3'; ctx.fillRect(0, 0, W, 10); }
    function intro() {
      background(); ctx.fillStyle = '#0e3441'; ctx.textAlign = 'center';
      ctx.font = '700 84px ' + FONT; ctx.fillText('Nest Quest', W / 2, 300);
      ctx.font = '500 40px ' + FONT; ctx.fillStyle = '#0a6a80'; ctx.fillText('Defeat chaos. Build calm.', W / 2, 370);
      ctx.font = '400 28px ' + FONT; ctx.fillStyle = '#3d5a66';
      ctx.fillText('Tiny chores, big little wins. A quick tour.', W / 2, 450);
      ctx.textAlign = 'left';
    }
    function outro() {
      background(); ctx.fillStyle = '#0e3441'; ctx.textAlign = 'center';
      ctx.font = '700 64px ' + FONT; ctx.fillText('Open Today. Start with 2 minutes.', W / 2, 320);
      ctx.font = '400 32px ' + FONT; ctx.fillStyle = '#3d5a66';
      ctx.fillText('Everything else is optional.', W / 2, 390);
      ctx.fillText('No streaks to lose. Nothing resets. Every step is small.', W / 2, 450);
      ctx.textAlign = 'left';
    }
    function slide(i, alpha) {
      const s = slides[i], img = images[i];
      background(); ctx.globalAlpha = alpha;
      const h = 640, w = h * img.naturalWidth / img.naturalHeight, x = 120, y = 40;
      ctx.save(); ctx.shadowColor = 'rgba(14,52,65,0.25)'; ctx.shadowBlur = 24; ctx.shadowOffsetY = 8;
      ctx.fillStyle = '#fff'; ctx.fillRect(x - 6, y - 6, w + 12, h + 12); ctx.restore();
      ctx.drawImage(img, x, y, w, h);
      const tx = x + w + 90;
      ctx.fillStyle = '#0a6a80'; ctx.font = '600 26px ' + FONT; ctx.fillText('Step ' + (i + 1) + ' of ' + slides.length, tx, 250);
      ctx.fillStyle = '#0e3441'; ctx.font = '700 48px ' + FONT; wrap(s.title, tx, 320, W - tx - 70, 58);
      ctx.fillStyle = '#3d5a66'; ctx.font = '400 30px ' + FONT; wrap(s.text, tx, 450, W - tx - 70, 42);
      ctx.globalAlpha = 1;
    }

    async function record() {
      await Promise.all(images.map(i => i.decode()));
      const stream = document.getElementById('c').captureStream(30);
      const rec = new MediaRecorder(stream, { mimeType: 'video/webm;codecs=vp9', videoBitsPerSecond: 1000000 });
      const chunks = []; rec.ondataavailable = e => e.data.size && chunks.push(e.data);
      rec.start(1000);
      const total = INTRO + slides.length * SECONDS + OUTRO, t0 = performance.now();
      await new Promise(done => {
        (function frame() {
          const t = (performance.now() - t0) / 1000;
          if (t >= total) return done();
          if (t < INTRO) intro();
          else if (t >= total - OUTRO) outro();
          else {
            const rel = t - INTRO, i = Math.min(slides.length - 1, Math.floor(rel / SECONDS)), within = rel - i * SECONDS;
            slide(i, Math.min(1, within / FADE));
          }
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
%w[--headless=new --no-sandbox --disable-gpu --window-size=1280,720].each { |a| opts.add_argument(a) }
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
