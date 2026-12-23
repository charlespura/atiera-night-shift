import { useEffect, useRef, useState } from 'react'
import { LINKS, type Content, type Room } from '../content'
import { media } from '../lib/hooks'

/** When each line of the call is heard, in milliseconds. */
const CUES = [300, 3000, 6200]
const CALL_ENDS = 9800

export function FrontDesk({ t }: { t: Content }) {
  const d = t.desk
  const [picked, setPicked] = useState('D106')
  const [line, setLine] = useState(-1)
  const audio = useRef<HTMLAudioElement>(null)
  const room = d.rooms.find((r) => r.no === picked) ?? (d.rooms[5] as Room)
  const talking = line >= 0

  useEffect(() => {
    if (!talking) return
    const timers = CUES.slice(1).map((ms, i) => setTimeout(() => setLine(i + 1), ms))
    timers.push(setTimeout(() => setLine(-1), CALL_ENDS))
    return () => timers.forEach(clearTimeout)
  }, [talking])

  const answer = () => {
    setLine(0)
    const a = audio.current
    if (a) {
      a.currentTime = 0
      a.volume = 0.7
      a.play().catch(() => {
        /* the subtitles still tell the story without sound */
      })
    }
  }
  const hangUp = () => {
    audio.current?.pause()
    setLine(-1)
  }
  const pick = (no: string) => {
    if (talking) hangUp()
    setPicked(no)
  }

  const count = (s: Room['status']) => d.rooms.filter((r) => r.status === s).length
  return (
    <section className="stretch desk" id="front-desk" data-time="12:13 AM">
      <div className="stretch__in">
        <div className="board">
          <header className="board__top">
            <img src={media('flame.webp')} alt="" width="20" height="25" />
            <strong>ATIÉRA</strong>
            <span>{d.board}</span>
          </header>
          <dl className="board__sums">
            {(['occupied', 'vacant', 'outOfOrder'] as const).map((s) => (
              <div key={s}>
                <dt>{d.status[s]}</dt>
                <dd>{count(s)}</dd>
              </div>
            ))}
          </dl>
          <div className="board__rooms" role="group" aria-label={`${d.board}, ${d.floor}`}>
            {d.rooms.map((r) => (
              <button key={r.no} type="button" aria-pressed={r.no === picked} onClick={() => pick(r.no)}>
                <strong>{r.no}</strong>
                <Status s={r.status} label={d.status[r.status]} />
                <span>{r.guest || r.note}</span>
              </button>
            ))}
          </div>
        </div>
        <div className="desk__say">
          <h2>{d.title}</h2>
          <p>{d.body}</p>
          <div className="slip" aria-live="polite">
            <p className="slip__no">{room.no}</p>
            <dl>
              <div>
                <dt>{d.guest}</dt>
                <dd>{room.guest || d.empty}</dd>
              </div>
              <div>
                <dt>{d.remarks}</dt>
                <dd>{room.note}</dd>
              </div>
            </dl>
            {room.no === 'D106' ? (
              <div className="call">
                <p>{talking ? d.call[line] : d.calling}</p>
                <button type="button" className={`plate${talking ? ' plate--quiet' : ''}`} onClick={talking ? hangUp : answer}>
                  <PhoneMark down={talking} />
                  {talking ? d.hangUp : d.answer}
                </button>
              </div>
            ) : (
              <p className="slip__line">{room.line}</p>
            )}
          </div>
          <p className="desk__origin">
            {d.origin.before}
            <a href={LINKS.atiera}>{d.origin.link}</a>
            {d.origin.after}
          </p>
          <audio ref={audio} preload="none" src={media('call.mp3')} />
        </div>
      </div>
    </section>
  )
}

function Status({ s, label }: { s: Room['status']; label: string }) {
  return <em className={`status status--${s}`}>{label}</em>
}

function PhoneMark({ down }: { down: boolean }) {
  return (
    <svg className="mark" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinejoin="round" aria-hidden="true" style={down ? { rotate: '135deg' } : undefined}>
      <path d="M6.5 3.5 9 4l1.3 4-2 1.7a12 12 0 0 0 6 6l1.7-2 4 1.3.5 2.5c0 1.7-1.3 3-3 3C10.5 20.5 3.5 13.5 3.5 6.5c0-1.7 1.3-3 3-3Z" />
    </svg>
  )
}
