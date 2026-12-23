import { useEffect, useState } from 'react'
import type { Content } from '../content'
import { detectOs, media, useInView } from '../lib/hooks'
import type { Release } from '../lib/release'
import { DownloadButton } from './DownloadButton'

interface Props {
  t: Content
  release: Release
  /** Set once the visitor has seen her on every camera. */
  haunted: boolean
}

export function Hero({ t, release, haunted }: Props) {
  const [os] = useState(detectOs)
  const [ref, inView] = useInView<HTMLElement>()
  const [far, setFar] = useState(false)
  const [near, setNear] = useState(false)
  const [sent, setSent] = useState(false)

  // Linger, and someone is standing under the exit sign. Come back after the cameras, and she is closer.
  // She only ever changes place while the hallway is out of sight or the page has gone still.
  useEffect(() => {
    if (!inView) {
      if (haunted) setNear(true)
      return
    }
    const wait = setTimeout(() => setFar(true), 9000)
    return () => clearTimeout(wait)
  }, [inView, haunted])

  const send = async () => {
    const url = location.origin + location.pathname
    try {
      if (navigator.share) await navigator.share({ title: 'ATIÉRA: Night Shift', url })
      else {
        await navigator.clipboard.writeText(url)
        setSent(true)
      }
    } catch {
      /* closed the share sheet */
    }
  }

  const frame = near ? 2 : far ? 1 : 0
  return (
    <section className="hero" id="top" ref={ref} data-time="11:54 PM">
      <div className="hero__hall" role="img" aria-label={t.hero.alt}>
        {[0, 1, 2].map((i) => (
          <img
            key={i}
            src={media(`hall-${i}.webp`)}
            alt=""
            className={i === frame ? 'is-on' : ''}
            loading={i === 0 ? 'eager' : 'lazy'}
            fetchPriority={i === 0 ? 'high' : 'low'}
          />
        ))}
      </div>
      <h1 className="hero__title">
        ATIÉRA <span>Night Shift</span>
      </h1>
      <div className="hero__foot">
        <p className="hero__hook">
          <span>{t.hero.hook[0]} </span>
          <span>{t.hero.hook[1]}</span>
        </p>
        <div className="hero__acts">
          {os === 'other' ? (
            <button type="button" className="plate" onClick={send}>
              {sent ? t.hero.sent : t.hero.send}
            </button>
          ) : (
            <DownloadButton os={os} build={release[os]} text={t.download} />
          )}
          <a className="textlink" href="#trailer">{t.hero.trailer}</a>
        </div>
        <p className="hero__about">
          {t.hero.about}
          {os === 'other' && ` ${t.hero.otherComputers}`}
        </p>
      </div>
    </section>
  )
}
