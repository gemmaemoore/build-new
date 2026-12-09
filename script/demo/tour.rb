# Builds a single self-contained HTML page (screenshots embedded) from
# docs/demo/captions.yml and script/demo/tour_template.html.
#   ruby script/demo/tour.rb /tmp/nest-quest-tour.html
require "base64"
require "cgi"
require "yaml"

ROOT = File.expand_path("../../docs/demo", __dir__)
TEMPLATE = File.expand_path("tour_template.html", __dir__)
out = ARGV.fetch(0) { abort "usage: ruby script/demo/tour.rb OUTPUT.html" }
captions = YAML.load_file(File.join(ROOT, "captions.yml"))

CHAPTERS = [
  [ "setup", "Get set up", "Two minutes of choices, then it is yours. Pick your rooms and chores once; every chosen chore is ready from day one.", [ 0, 1, 2 ] ],
  [ "day", "Your day", "Today asks for one small thing. Starting counts, stuck is allowed, and every win pays out.", [ 3, 4, 5, 6 ] ],
  [ "stack", "Go bigger", "When you have energy, stack chores against a timer or a boss. Both are optional.", [ 7, 8, 9 ] ],
  [ "treats", "Treats and rewards", "Coins buy a cosy cottage and real treats you choose. Each child has a purse of their own.", [ 10, 11, 12 ] ],
  [ "help", "Need a hand?", "Help is always one tap away.", [ 13 ] ]
].freeze

esc = ->(s) { CGI.escapeHTML(s) }
body = CHAPTERS.map do |id, title, intro, indexes|
  steps = indexes.map do |i|
    c = captions[i]
    data = Base64.strict_encode64(File.binread(File.join(ROOT, "screens", "#{c['file']}.png")))
    <<~STEP
      <article class="step">
        <figure class="phone"><img src="data:image/png;base64,#{data}" alt="#{esc.(c['title'])}: a phone screenshot of Nest Quest" width="390" height="844" loading="lazy"></figure>
        <div class="copy"><p class="count">Screen #{i + 1} of #{captions.size}</p><h3>#{esc.(c['title'])}</h3><p>#{esc.(c['text'])}</p></div>
      </article>
    STEP
  end
  %(<section class="chapter" id="#{id}" aria-labelledby="h-#{id}">\n<header class="chapter-head"><h2 id="h-#{id}">#{esc.(title)}</h2><p>#{esc.(intro)}</p></header>\n#{steps.join}\n</section>)
end

File.write(out, File.read(TEMPLATE).sub("%%CHAPTERS%%", body.join("\n")))
puts "wrote #{out} (#{(File.size(out) / 1024.0 / 1024).round(1)} MB)"
