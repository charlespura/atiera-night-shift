import { useEffect, useState } from 'react'
import { CONTENT, LINKS, type Content, type Lang } from '../content'
import { media } from '../lib/hooks'

interface Props {
  open: boolean
  t: Content
  lang: Lang
  setLang: (l: Lang) => void
}

/** The clock shows the in-game time of whichever part of the night is on screen. */
export function Nav({ open, t, lang, setLang }: Props) {
  const [time, setTime] = useState('11:54 PM')
  const [solid, setSolid] = useState(false)

  useEffect(() => {
    const parts = [...document.querySelectorAll<HTMLElement>('[data-time]')]
    let frame = 0
    const read = () => {
      frame = 0
      setSolid(scrollY > innerHeight * 0.5)
      const line = innerHeight * 0.45
      const now = parts.filter((p) => p.getBoundingClientRect().top <= line).at(-1)
      if (now?.dataset.time) setTime(now.dataset.time)
    }
    const onScroll = () => {
      frame ||= requestAnimationFrame(read)
    }
    read()
    addEventListener('scroll', onScroll, { passive: true })
    addEventListener('resize', onScroll)
    return () => {
      cancelAnimationFrame(frame)
      removeEventListener('scroll', onScroll)
      removeEventListener('resize', onScroll)
    }
  }, [])

  return (
    <header className={`nav${solid ? ' nav--solid' : ''}`}>
      <a className="nav__brand" href="#top" aria-label="ATIÉRA: Night Shift">
        <img src={media('flame.webp')} alt="" width="26" height="33" />
        <span>Night Shift</span>
      </a>
      <time className="nav__clock" title={t.nav.clock}>
        <span className="sr">{t.nav.clock}: </span>
        {time}
      </time>
      <nav className="nav__links">
        <a href="#front-desk">{t.nav.desk}</a>
        <a href="#cameras">{t.nav.cameras}</a>
        <a href="#nights">{t.nav.nights}</a>
        {open && <a href={LINKS.repo}>{t.nav.source}</a>}
      </nav>
      <div className="nav__lang" role="group" aria-label={t.nav.language}>
        {(Object.keys(CONTENT) as Lang[]).map((l) => (
          <button key={l} type="button" lang={l} aria-pressed={l === lang} onClick={() => setLang(l)}>
            <span className="nav__long">{CONTENT[l].langName}</span>
            <span className="nav__short" aria-hidden="true">{l === 'en' ? 'EN' : 'FIL'}</span>
          </button>
        ))}
      </div>
      <a className="nav__get" href="#check-in">{t.nav.download}</a>
    </header>
  )
}
