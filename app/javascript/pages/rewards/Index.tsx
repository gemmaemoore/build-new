import { FormEvent, useState } from "react"
import { Head, router, usePage } from "@inertiajs/react"
import { AppShell } from "@/components/AppShell"
import { PageHeader } from "@/components/PageHeader"
import { Badge } from "@/components/ui/badge"
import { Button } from "@/components/ui/button"
import { DropdownMenu, DropdownMenuContent, DropdownMenuItem, DropdownMenuTrigger } from "@/components/ui/dropdown-menu"
import { EmptyState } from "@/components/ui/empty-state"
import { Input } from "@/components/ui/input"
import { Select } from "@/components/ui/select"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog"

import type { PageProps } from "@/types/inertia"

type Reward = { id: number; title: string; cost: number; note: string | null; category: string; member_id: number | null; member_name: string | null; balance: number }
type Purse = { id: number; name: string; coins: number }
type Redemption = { id: number; title: string; note: string | null; cost: number; member_name: string | null; redeemed_at: string; given: boolean }
type Idea = { title: string; cost: number; note?: string }
type IdeaGroup = { key: string; label: string; items: Idea[] }
type Member = { id: number; name: string }

const DESCRIPTION = "Real-world rewards for your coins: a sweet treat, a pamper evening, pocket money for the kids. You choose what's on the list."

type FormState = { title: string; cost: string; note: string; member_id: string; category: string }
const blank: FormState = { title: "", cost: "50", note: "", member_id: "", category: "custom" }

function RewardForm({
  reward,
  members,
  onClose,
}: {
  reward: Reward | null
  members: Member[]
  onClose: () => void
}) {
  const [data, setData] = useState<FormState>(
    reward
      ? { title: reward.title, cost: String(reward.cost), note: reward.note ?? "", member_id: reward.member_id ? String(reward.member_id) : "", category: reward.category }
      : blank,
  )
  const errors = usePage<PageProps>().props.errors ?? {}
  const set = (key: keyof FormState, value: string) => setData((d) => ({ ...d, [key]: value }))

  const submit = (e: FormEvent) => {
    e.preventDefault()
    const options = { preserveScroll: true, onSuccess: onClose }
    if (reward) router.patch(`/rewards/${reward.id}`, data, options)
    else router.post("/rewards", data, options)
  }

  return (
    <Dialog open onOpenChange={(open) => !open && onClose()}>
      <DialogContent size="md">
        <form onSubmit={submit} className="space-y-4">
          <DialogHeader>
            <DialogTitle>{reward ? "Edit reward" : "Add a reward"}</DialogTitle>
            <DialogDescription>Something you'd really enjoy, and what it costs in coins.</DialogDescription>
          </DialogHeader>
          <div className="space-y-2">
            <label htmlFor="reward-title">What is it?</label>
            <Input id="reward-title" value={data.title} maxLength={80} placeholder="Pamper evening" aria-invalid={!!errors.title} onChange={(e) => set("title", e.target.value)} />
            {errors.title && <p className="text-xs text-danger-display">{errors.title}</p>}
          </div>
          <div className="grid gap-4 sm:grid-cols-2">
            <div className="space-y-2">
              <label htmlFor="reward-cost">Price in coins</label>
              <Input id="reward-cost" type="number" min={1} max={5000} value={data.cost} aria-invalid={!!errors.cost} onChange={(e) => set("cost", e.target.value)} />
              {errors.cost && <p className="text-xs text-danger-display">{errors.cost}</p>}
            </div>
            <div className="space-y-2">
              <label htmlFor="reward-note">Note (optional)</label>
              <Input id="reward-note" value={data.note} maxLength={60} placeholder="£1" onChange={(e) => set("note", e.target.value)} />
            </div>
          </div>
          {members.length > 0 && (
            <div className="space-y-2">
              <label htmlFor="reward-member">Who is it for?</label>
              <Select id="reward-member" value={data.member_id} onChange={(e) => set("member_id", e.target.value)}>
                <option value="">Anyone</option>
                {members.map((m) => <option key={m.id} value={m.id}>{m.name}</option>)}
              </Select>
            </div>
          )}
          {errors.base && <p className="text-sm text-danger-display" role="alert">{errors.base}</p>}
          <DialogFooter>
            <Button type="button" variant="ghost" onClick={onClose}>Cancel</Button>
            <Button type="submit">{reward ? "Save" : "Add reward"}</Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  )
}

export default function Rewards() {
  const { props } = usePage<PageProps<{ pot: number; purses: Purse[]; rewards: Reward[]; redemptions: Redemption[]; suggestions: IdeaGroup[]; members: Member[] }>>()
  const { pot, purses, rewards, redemptions, suggestions, members } = props
  const [editing, setEditing] = useState<Reward | "new" | null>(null)
  const [confirm, setConfirm] = useState<Reward | null>(null)

  const have = new Set(rewards.map((r) => r.title.toLowerCase()))
  const addIdea = (group: IdeaGroup, idea: Idea) =>
    router.post("/rewards", { title: idea.title, cost: idea.cost, note: idea.note ?? "", category: group.key }, { preserveScroll: true })
  const toGive = redemptions.filter((r) => !r.given).length

  return (
    <>
      <Head title="Rewards">
        <meta name="description" content={DESCRIPTION} />
        <meta property="og:title" content="Rewards" />
        <meta property="og:description" content={DESCRIPTION} />
      </Head>
      <AppShell>
        <PageHeader
          title="Rewards"
          description="Real treats for your coins. You choose the list, and anything for the kids is yours to hand out."
          actions={<Button onClick={() => setEditing("new")}>Add a reward</Button>}
        />

        <section className="mt-4" aria-label="Coins to spend">
          <ul className="flex list-none flex-wrap gap-2 p-0">
            <li><Badge tone="signal">Family pot: {pot} coins</Badge></li>
            {purses.map((p) => <li key={p.id}><Badge tone="accent">{p.name}: {p.coins} coins</Badge></li>)}
          </ul>
          {purses.length > 0 && (
            <p className="caption mt-2">
              Quests you give to someone pay into their own purse, and rewards for them come out of it. Everything else goes to the family pot.
            </p>
          )}
        </section>

        <section className="mt-6" aria-label="Your rewards">
          <h2>Your rewards</h2>
          {rewards.length === 0 ? (
            <EmptyState className="mt-3" monster="doom_pile_dragon" title="No rewards yet" action={<Button onClick={() => setEditing("new")}>Add your own</Button>}>
              Pick a few ideas below, or add something only you would love.
            </EmptyState>
          ) : (
            <ul className="mt-4 grid list-none gap-4 p-0 sm:grid-cols-2">
              {rewards.map((r) => {
                const short = r.cost - r.balance
                return (
                  <li key={r.id} className="rounded-2xl border border-hairline bg-surface p-4">
                    <div className="flex items-start gap-2">
                      <h3 className="flex-1">{r.title}</h3>
                      <DropdownMenu>
                        <DropdownMenuTrigger asChild>
                          <Button size="sm" variant="ghost" aria-label={`More actions: ${r.title}`}>More</Button>
                        </DropdownMenuTrigger>
                        <DropdownMenuContent align="end">
                          <DropdownMenuItem onSelect={() => setEditing(r)}>Edit</DropdownMenuItem>
                          <DropdownMenuItem onSelect={() => router.delete(`/rewards/${r.id}`, { preserveScroll: true })}>Remove</DropdownMenuItem>
                        </DropdownMenuContent>
                      </DropdownMenu>
                    </div>
                    <div className="mt-2 flex flex-wrap gap-2">
                      <Badge tone="signal">{r.cost} coins</Badge>
                      {r.note && <Badge tone="neutral">{r.note}</Badge>}
                      {r.member_name && <Badge tone="accent">For {r.member_name}</Badge>}
                    </div>
                    {short > 0 && (
                      <>
                        <div
                          className="mt-3 h-2 overflow-hidden rounded-full bg-hairline"
                          role="progressbar"
                          aria-label={`Coins towards ${r.title}`}
                          aria-valuemin={0}
                          aria-valuemax={r.cost}
                          aria-valuenow={r.balance}
                        >
                          <div className="h-full rounded-full bg-accent-strong" style={{ width: `${Math.round((r.balance / r.cost) * 100)}%` }} />
                        </div>
                        <p className="caption mt-1">{short} coins to go</p>
                      </>
                    )}
                    <Button className="mt-3" size="sm" disabled={short > 0} onClick={() => setConfirm(r)}>
                      {short > 0 ? "Not yet" : "Treat yourself"}
                    </Button>
                  </li>
                )
              })}
            </ul>
          )}
        </section>

        <details className="mt-10" open={rewards.length === 0}>
          <summary className="cursor-pointer">Ideas to add</summary>
          <div className="mt-4 space-y-6">
            {suggestions.map((group) => (
              <section key={group.key} aria-label={group.label}>
                <h3 className="heading-sm">{group.label}</h3>
                <ul className="mt-2 flex list-none flex-wrap gap-2 p-0">
                  {group.items.map((idea) => (
                    <li key={idea.title}>
                      <button
                        type="button"
                        className="toggle-button"
                        disabled={have.has(idea.title.toLowerCase())}
                        aria-label={`Add idea: ${idea.title}, ${idea.cost} coins`}
                        onClick={() => addIdea(group, idea)}
                      >
                        {have.has(idea.title.toLowerCase()) ? "Added: " : "+ "}{idea.title} · {idea.cost}
                      </button>
                    </li>
                  ))}
                </ul>
              </section>
            ))}
            <p className="caption">Prices are only a starting point. Edit any reward to match what feels fair in your home.</p>
          </div>
        </details>

        {redemptions.length > 0 && (
          <section className="mt-10" aria-label="Rewards enjoyed">
            <h2>Rewards enjoyed</h2>
            <p className="caption mt-1">{toGive > 0 ? `${toGive} still to hand over.` : "Everything has been handed over."}</p>
            <ul className="mt-3 list-none divide-y divide-hairline p-0">
              {redemptions.map((r) => (
                <li key={r.id} className="flex flex-wrap items-center gap-3 py-3">
                  <div className="flex-1">
                    <p>
                      <strong>{r.title}</strong>
                      {r.note ? ` (${r.note})` : ""}
                      {r.member_name ? ` for ${r.member_name}` : ""}
                    </p>
                    <p className="caption">{new Date(r.redeemed_at).toLocaleDateString(undefined, { day: "numeric", month: "short" })} · {r.cost} coins</p>
                  </div>
                  <Button
                    size="sm"
                    variant={r.given ? "ghost" : "secondary"}
                    aria-label={`${r.given ? "Mark as not yet given" : "Mark as given"}: ${r.title}`}
                    onClick={() => router.post(`/reward_redemptions/${r.id}/give`, {}, { preserveScroll: true })}
                  >
                    {r.given ? "Given ✓" : "Mark as given"}
                  </Button>
                </li>
              ))}
            </ul>
          </section>
        )}

        {editing && <RewardForm key={editing === "new" ? "new" : editing.id} reward={editing === "new" ? null : editing} members={members} onClose={() => setEditing(null)} />}

        <Dialog open={confirm !== null} onOpenChange={(open) => !open && setConfirm(null)}>
          <DialogContent size="sm">
            <DialogHeader>
              <DialogTitle>Treat yourself?</DialogTitle>
              <DialogDescription>
                {confirm && <>Spend <strong>{confirm.cost} coins</strong> {confirm.member_name ? `from ${confirm.member_name}'s purse` : "from the family pot"} on {confirm.title}? {confirm.member_name ? `${confirm.member_name} will` : "You'll"} have {confirm.balance - confirm.cost} left.</>}
              </DialogDescription>
            </DialogHeader>
            <DialogFooter>
              <Button variant="ghost" onClick={() => setConfirm(null)}>Not now</Button>
              <Button
                onClick={() => {
                  if (confirm) router.post(`/rewards/${confirm.id}/redeem`, {}, { preserveScroll: true })
                  setConfirm(null)
                }}
              >
                Yes, spend them
              </Button>
            </DialogFooter>
          </DialogContent>
        </Dialog>
      </AppShell>
    </>
  )
}
