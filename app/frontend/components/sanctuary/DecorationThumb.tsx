import { DECORATION_ART } from "@/components/sanctuary/decorations"
import { cn } from "@/lib/utils"

// A small picture of one decoration for the shop. The art is drawn in the
// cottage's 400x300 space, so a thumbnail is the same art cropped to the area
// its slot occupies (x y width height). A few pieces are wider or taller.
const SLOT_VIEW: Record<string, [number, number, number, number]> = {
  rug: [95, 218, 225, 62],
  plant: [25, 130, 100, 140],
  lamp: [300, 150, 70, 80],
  wall: [130, 30, 140, 110],
}

const PIECE_VIEW: Record<string, [number, number, number, number]> = {
  pendant_light: [300, 100, 70, 90],
  fairy_lights: [10, 40, 380, 60],
}

export function DecorationThumb({ itemKey, slot, className }: { itemKey: string; slot: string; className?: string }) {
  const art = DECORATION_ART[itemKey]
  if (!art) return null
  const [x, y, w, h] = PIECE_VIEW[itemKey] ?? SLOT_VIEW[slot] ?? [0, 0, 400, 300]

  return (
    <svg
      viewBox={`${x} ${y} ${w} ${h}`}
      preserveAspectRatio="xMidYMid meet"
      aria-hidden="true"
      className={cn("shrink-0 rounded-lg bg-accent-faded", className)}
    >
      {art}
    </svg>
  )
}
