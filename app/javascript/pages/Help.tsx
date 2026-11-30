import { Head, Link, router, usePage } from "@inertiajs/react"
import { AppShell } from "@/components/AppShell"
import { PageHeader } from "@/components/PageHeader"
import { Button } from "@/components/ui/button"
import { BirdSays } from "@/components/ui/bird-says"

import type { PageProps } from "@/types/inertia"

type Step = { key: string; label: string; detail: string; href: string; cta: string; done: boolean }

const DESCRIPTION = "How Nest Quest works in a minute: where to start, what coins and XP are, and answers to common questions."

const IDEAS = [
  { title: "One thing at a time", text: "Today shows a single small quest. Tap Start with 2 minutes. You don't have to finish it; starting counts." },
  { title: "Wins earn coins and XP", text: "XP grows the family level. Coins buy cottage treats and real rewards. Nothing you earn is ever taken away." },
  { title: "Little surprises", text: "Now and then the bird finds a bonus after a win, and there's a lucky button every day. They're always extra." },
  { title: "Stack for a bigger win", text: "Bundle chores into a boss battle. Clear them all for a bigger payout. Tidy blitz is the same idea, against a timer." },
]

const FAQ = [
  { q: "What if I miss a day, or a week?", a: "Nothing resets and nothing is lost. There are no streaks to break. Open the app whenever you like and do one small thing." },
  { q: "What are XP and coins?", a: "XP (points) raises your level, which unlocks cottage rooms. Coins are for spending: decorations for the cottage and real-world rewards you choose yourself." },
  { q: "How do my kids use it?", a: "Add them under Settings, then give chores to them when you add or edit a quest. They earn coins into their own purse, and you set rewards for them (like pocket money) on the Rewards page. They share your login." },
  { q: "I tapped Done by mistake.", a: "Tap \"Oops, undo that\" on the win screen, or undo it from the Quest Board. The coins come back out of the same purse." },
  { q: "Can I get a reminder?", a: "Yes. Turn on the daily reminder in Settings, by email or as a notification on this device. It stays quiet if you've already done something that day." },
  { q: "Can I put it on my phone?", a: "Open Nest Quest in your phone's browser and choose Add to Home Screen. Pressing the icon then offers shortcuts to add a to-do or start a blitz." },
  { q: "A quest feels too big.", a: "Open it and tap Break it into tiny steps. For a one-off, you can turn those steps into real tiny quests." },
]

export default function Help() {
  const { props } = usePage<PageProps<{ steps: Step[]; guide_hidden: boolean }>>()
  const { steps, guide_hidden } = props
  const done = steps.filter((s) => s.done).length

  return (
    <>
      <Head title="Help">
        <meta name="description" content={DESCRIPTION} />
        <meta property="og:title" content="Help" />
        <meta property="og:description" content={DESCRIPTION} />
      </Head>
      <AppShell>
        <PageHeader title="Help" description="Not sure where to start? You're in the right place. Take it one step at a time." />

        <BirdSays className="mt-6 max-w-xl">
          <p>
            <strong>The short version:</strong> open Today, tap Start with 2 minutes, then Done. Everything else is optional.
          </p>
        </BirdSays>

        <section className="mt-8" aria-label="Getting started">
          <h2>Getting started</h2>
          <p className="mt-1 caption">{done} of {steps.length} done. These tick themselves off as you go.</p>
          <ol className="mt-4 max-w-xl list-none space-y-3 p-0">
            {steps.map((s, i) => (
              <li key={s.key} className="flex items-start gap-3 rounded-xl border border-hairline bg-surface p-4">
                <span
                  className={`flex h-7 w-7 shrink-0 items-center justify-center rounded-full border text-sm ${s.done ? "border-accent-strong bg-accent text-on-accent" : "border-hairline text-ink-muted"}`}
                  aria-hidden="true"
                >
                  {s.done ? "✓" : i + 1}
                </span>
                <div className="flex-1">
                  <h3 className="heading-sm">
                    {s.label}
                    <span className="sr-only">{s.done ? " (done)" : " (to do)"}</span>
                  </h3>
                  <p className="caption">{s.detail}</p>
                  {!s.done && (
                    <Button asChild size="sm" variant="secondary" className="mt-2">
                      <Link href={s.href}>{s.cta}</Link>
                    </Button>
                  )}
                </div>
              </li>
            ))}
          </ol>
          <div className="mt-4">
            {guide_hidden ? (
              <Button variant="ghost" size="sm" onClick={() => router.post("/help/restore", {}, { preserveScroll: true })}>
                Show the getting-started tips on Today again
              </Button>
            ) : (
              <Button variant="ghost" size="sm" onClick={() => router.post("/help/hide", {}, { preserveScroll: true })}>
                Hide the getting-started tips on Today
              </Button>
            )}
          </div>
        </section>

        <section className="mt-10" aria-label="How it works">
          <h2>How it works</h2>
          <ul className="mt-4 grid list-none gap-4 p-0 sm:grid-cols-2">
            {IDEAS.map((idea) => (
              <li key={idea.title} className="rounded-2xl border border-hairline bg-surface p-4">
                <h3 className="heading-sm">{idea.title}</h3>
                <p className="mt-1">{idea.text}</p>
              </li>
            ))}
          </ul>
        </section>

        <section className="mt-10 max-w-xl" aria-label="Common questions">
          <h2>Common questions</h2>
          <div className="mt-4 space-y-2">
            {FAQ.map((item) => (
              <details key={item.q} className="rounded-xl border border-hairline bg-surface p-4">
                <summary className="cursor-pointer">{item.q}</summary>
                <p className="mt-2">{item.a}</p>
              </details>
            ))}
          </div>
        </section>
      </AppShell>
    </>
  )
}
