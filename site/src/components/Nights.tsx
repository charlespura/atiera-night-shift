import { useEffect, useRef, useState } from 'react'
import type { Content } from '../content'
import { media, prefersReducedMotion, useInView } from '../lib/hooks'

const CLOSE = 780
const TRAVEL = 620

/** The lobby elevator. Each button takes you to one of the three nights. */
export function Nights({ t }: { t: Content }) {
  const [ref, inView] = useInView<HTMLDivElement>('-30% 0px')
  const [night, setNight] = useState(0)
  const [target, setTarget] = useState(0)
  const [open, setOpen] = useState(false)
  const ding = useRef<HTMLAudioElement>(null)
  const timers = useRef<number[]>([])
  const met = useRef(false)
  const c = t.nights
  const now = c.list[night] ?? c.list[0]!

  // The doors open by themselves once, the first time someone walks up to them.
  useEffect(() => {
    if (!inView || met.current) return
    met.current = true
    const wait = setTimeout(() => setOpen(true), 350)
    return () => clearTimeout(wait)
  }, [inView])
  useEffect(() => () => timers.current.forEach(clearTimeout), [])

  const ride = (n: number) => {
    if (n === target) return
    timers.current.forEach(clearTimeout)
    met.current = true
    setTarget(n)
    if (prefersReducedMotion()) {
      setNight(n)
      setOpen(true)
      return
    }
    setOpen(false)
    timers.current = [
      window.setTimeout(() => setNight(n), CLOSE),
      window.setTimeout(() => {
        const a = ding.current
        if (a) {
          a.currentTime = 0
          a.volume = 0.35
          a.play().catch(() => {
            /* silent is fine */
          })
        }
        setOpen(true)
      }, CLOSE + TRAVEL),
    ]
  }

  return (
    <section className="stretch nights" id="nights" data-time="2:10 AM">
      <div className="nights__runner" aria-hidden="true" />
      <div className="stretch__in">
        <div className="nights__say">
          <h2>{c.title}</h2>
          <p>{c.body}</p>
        </div>
        <div className={`lift${open ? ' is-open' : ''}`} ref={ref}>
          <div className="lift__well" role="img" aria-label={now.alt}>
            {c.list.map((n, i) => (
              <img key={n.date} src={media(`night-${i + 1}.webp`)} alt="" width="720" height="952" loading="lazy" className={i === night ? 'is-on' : ''} />
            ))}
            <img className="lift__door lift__door--a" src={media('lift-door-a.webp')} alt="" width="279" height="849" loading="lazy" />
            <img className="lift__door lift__door--b" src={media('lift-door-b.webp')} alt="" width="279" height="849" loading="lazy" />
          </div>
          <span className="lift__led" aria-hidden="true">{night + 1}</span>
        </div>
        <div className="nights__pick">
          <div className="panel" role="group" aria-label={c.pick}>
            {c.list.map((n, i) => (
              <button key={n.date} type="button" aria-pressed={i === target} aria-label={`${c.night} ${i + 1}, ${n.date}`} onClick={() => ride(i)}>
                {i + 1}
              </button>
            ))}
          </div>
          <div className={`nights__card${open ? ' is-open' : ''}`} aria-live="polite">
            <h3>{now.date}</h3>
            <p>{now.text}</p>
          </div>
        </div>
        <audio ref={ding} preload="none" src={media('ding.mp3')} />
      </div>
    </section>
  )
}
