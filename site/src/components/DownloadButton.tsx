import type { Content } from '../content'
import type { Build } from '../lib/release'

interface Props {
  os: 'windows' | 'mac'
  build: Build
  text: Content['download']
  quiet?: boolean
}

/** A brass plate, like the ones on the hotel doors. */
export function DownloadButton({ os, build, text, quiet = false }: Props) {
  const cls = `plate${quiet ? ' plate--quiet' : ''}`
  if (!build.ready) {
    return (
      <span className={`${cls} plate--off`} role="link" aria-disabled="true">
        <OsMark os={os} />
        <span>{text.soon}</span>
      </span>
    )
  }
  return (
    <a className={cls} href={build.url}>
      <OsMark os={os} />
      <span>{text[os]}</span>
      <span className="plate__size">{build.size}</span>
    </a>
  )
}

/** Generic drawings (a windowed screen and a laptop), not the companies' logos. */
export function OsMark({ os }: { os: 'windows' | 'mac' }) {
  return (
    <svg className="mark" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinejoin="round" strokeLinecap="round" aria-hidden="true">
      {os === 'windows' ? (
        <>
          <rect x="3" y="4" width="18" height="12.5" rx="1" />
          <path d="M12 16.5V20M8 20h8" />
        </>
      ) : (
        <>
          <path d="M5 5.5h14v10H5z" />
          <path d="M2.5 18.5h19l-1.6-3H4.1z" />
        </>
      )}
    </svg>
  )
}
