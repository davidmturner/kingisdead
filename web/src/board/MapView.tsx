import { factions, factionNames, type GameView, type Region, type RegionView } from '../api'
import { pathFor, regionAnchors, regionShapes, viewBox } from './geometry'

interface Props {
  view: GameView
  /** Regions the current choice can pick, if any. */
  selectable?: Set<Region>
  onSelect?: (region: Region) => void
}

function holderText(r: RegionView): string {
  switch (r.holder.kind) {
    case 'open':
      return 'open'
    case 'unstable':
      return 'unstable'
    case 'controlled':
      return `${factionNames[r.holder.faction]} control`
  }
}

function describeRegion(r: RegionView, contested: boolean): string {
  const counts = factions
    .filter((f) => r.followers[f] > 0)
    .map((f) => `${r.followers[f]} ${factionNames[f]}`)
    .join(', ')
  return `${r.region}, ${holderText(r)}${contested ? ', contested' : ''}. Followers: ${counts || 'none'}.`
}

export function MapView({ view, selectable, onSelect }: Props) {
  const contested = view.track.find((s) => s.contested)?.region
  return (
    <svg
      className="map"
      viewBox={`0 0 ${viewBox.width} ${viewBox.height}`}
      role="img"
      aria-label="Map of Britain"
    >
      <defs>
        <pattern id="unrest" width="8" height="8" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">
          <rect width="8" height="8" fill="var(--land)" />
          <line x1="0" y1="0" x2="0" y2="8" stroke="var(--france)" strokeWidth="2.5" strokeOpacity="0.8" />
        </pattern>
      </defs>
      <rect className="sea" width={viewBox.width} height={viewBox.height} />
      {view.regions.map((r) => {
        const canSelect = selectable?.has(r.region) ?? false
        const fill =
          r.holder.kind === 'controlled'
            ? `var(--${r.holder.faction.toLowerCase()}-wash)`
            : r.holder.kind === 'unstable'
              ? 'url(#unrest)'
              : 'var(--land)'
        return (
          <path
            key={r.region}
            d={pathFor(regionShapes[r.region])}
            className={['region', r.region === contested ? 'contested' : '', canSelect ? 'selectable' : '']
              .filter(Boolean)
              .join(' ')}
            fill={fill}
            tabIndex={canSelect ? 0 : undefined}
            role={canSelect ? 'button' : undefined}
            aria-label={describeRegion(r, r.region === contested)}
            onClick={canSelect ? () => onSelect?.(r.region) : undefined}
            onKeyDown={
              canSelect
                ? (e) => {
                    if (e.key === 'Enter' || e.key === ' ') {
                      e.preventDefault()
                      onSelect?.(r.region)
                    }
                  }
                : undefined
            }
          />
        )
      })}
      {view.regions.map((r) => {
        const [x, y] = regionAnchors[r.region]
        const present = factions.filter((f) => r.followers[f] > 0)
        // Leave room for the holder's name when there is one.
        const tokenY = r.holder.kind === 'open' ? 12 : 30
        return (
          <g key={r.region} className="region-label" transform={`translate(${x} ${y})`} aria-hidden="true">
            <text className="region-name" y={-12}>
              {r.region}
            </text>
            {r.holder.kind === 'controlled' && (
              <text className="region-holder" y={6}>
                {factionNames[r.holder.faction]}
              </text>
            )}
            {r.holder.kind === 'unstable' && (
              <text className="region-holder" y={6}>
                unstable
              </text>
            )}
            {present.map((f, i) => {
              const cx = (i - (present.length - 1) / 2) * 26
              return (
                <g key={f} transform={`translate(${cx} ${tokenY})`}>
                  <circle r={11} className={`token ${f.toLowerCase()}`} />
                  <text className="token-count" y={4}>
                    {r.followers[f]}
                  </text>
                </g>
              )
            })}
          </g>
        )
      })}
      <g className="france" transform="translate(330 640)" aria-label={`France holds ${view.instabilityDiscsLeft} instability discs`}>
        <text className="region-name" x={0} y={-18}>
          France
        </text>
        {Array.from({ length: view.instabilityDiscsLeft }, (_, i) => (
          <circle key={i} cx={(i - 1) * 26} cy={4} r={10} className="instability" />
        ))}
      </g>
    </svg>
  )
}
