import { useEffect, useRef } from 'react'
import { LINKS, type Content } from '../content'
import { media, prefersReducedMotion } from '../lib/hooks'
import type { Release } from '../lib/release'
import { DownloadButton } from './DownloadButton'

/** The end of the hallway. The lights are out, and the pointer is a flashlight. */
export function CheckIn({ t, release }: { t: Content; release: Release }) {
  const door = useRef<HTMLDivElement>(null)
  const c = t.checkin

  useEffect(() => {
    const el = door.current
    if (!el || prefersReducedMotion() || !matchMedia('(hover: hover)').matches) return
    let x = 0.62
    let y = 0.5
    let gx = x
    let gy = y
    let frame = 0
    const tick = () => {
      x += (gx - x) * 0.14
      y += (gy - y) * 0.14
      el.style.setProperty('--x', `${x * 100}%`)
      el.style.setProperty('--y', `${y * 100}%`)
      frame = Math.abs(gx - x) + Math.abs(gy - y) > 0.001 ? requestAnimationFrame(tick) : 0
    }
    const move = (e: PointerEvent) => {
      const r = el.getBoundingClientRect()
      if (e.clientY < r.top - 200 || e.clientY > r.bottom + 200) return
      gx = (e.clientX - r.left) / r.width
      gy = (e.clientY - r.top) / r.height
      frame ||= requestAnimationFrame(tick)
    }
    addEventListener('pointermove', move, { passive: true })
    return () => {
      removeEventListener('pointermove', move)
      cancelAnimationFrame(frame)
    }
  }, [])

  return (
    <section className="checkin" id="check-in" data-time="2:58 AM">
      <div className="door" ref={door} role="img" aria-label={c.alt}>
        <img src={media('d106.webp')} alt="" loading="lazy" />
        <img src={media('d106.webp')} alt="" loading="lazy" className="door__lit" />
      </div>
      <div className="checkin__in">
        <h2>{c.title}</h2>
        <div className="checkin__sides">
          {(['windows', 'mac'] as const).map((os) => (
            <div key={os} className="side">
              <h3>{c[os].name}</h3>
              <DownloadButton os={os} build={release[os]} text={t.download} />
              <ol>
                {c[os].steps.map((s) => (
                  <li key={s}>{s}</li>
                ))}
              </ol>
            </div>
          ))}
        </div>
        <div className="controls">
          <h3>{c.controls.title}</h3>
          <dl>
            {c.controls.keys.map(([key, does]) => (
              <div key={key}>
                <dt>{key.split(' ').map((k) => <kbd key={k}>{k}</kbd>)}</dt>
                <dd>{does}</dd>
              </div>
            ))}
          </dl>
        </div>
        <p className="checkin__note">{c.why}</p>
        <p className="checkin__note">
          {c.early.before}
          <a href={release.open ? LINKS.issues : LINKS.portfolio}>{c.early.link}</a>
          {c.early.after}
        </p>
      </div>
    </section>
  )
}
