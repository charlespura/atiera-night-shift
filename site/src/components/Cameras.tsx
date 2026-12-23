import { useCallback, useEffect, useRef, useState } from 'react'
import type { Content } from '../content'
import { media, prefersReducedMotion, useInView } from '../lib/hooks'
import feeds from '../feeds.json'

type Box = [number, number, number, number]
const BOXES = feeds as unknown as Record<string, Box[]>

/** Where she is, step by step. `cam` is the camera that sees it; `shots` is what each camera shows. */
const NIGHT: { cam: number; shots: [string, string, string, string] }[] = [
  { cam: -1, shots: ['cam1_0', 'cam2_0', 'cam3_0', 'cam4_0'] },
  { cam: 2, shots: ['cam1_0', 'cam2_0', 'cam3_1', 'cam4_0'] },
  { cam: 2, shots: ['cam1_0', 'cam2_0', 'cam3_2', 'cam4_0'] },
  { cam: 1, shots: ['cam1_0', 'cam2_1', 'cam3_1', 'cam4_0'] },
  { cam: 1, shots: ['cam1_0', 'cam2_2', 'cam3_1', 'cam4_0'] },
  { cam: 1, shots: ['cam1_0', 'cam2_3', 'cam3_1', 'cam4_0'] },
  { cam: 1, shots: ['cam1_0', 'cam2_4', 'cam3_1', 'cam4_0'] },
  { cam: 0, shots: ['cam1_1', 'cam2_0', 'cam3_1', 'cam4_0'] },
  { cam: 3, shots: ['cam1_0', 'cam2_0', 'cam3_1', 'cam4_1'] },
]
const CAMS = [0, 1, 2, 3] as const
const feed = (shot: string) => media(`${shot.replace('_', '-')}.webp`)

export function Cameras({ t, onSeen }: { t: Content; onSeen: () => void }) {
  const [ref, inView] = useInView<HTMLElement>('-25% 0px')
  const [cam, setCam] = useState(1)
  const [step, setStep] = useState(0)
  const [lost, setLost] = useState(false)
  const [glitch, setGlitch] = useState(0)
  const [touched, setTouched] = useState(false)
  const now = NIGHT[step] ?? NIGHT[0]!
  const shot = now.shots[cam] ?? 'cam2_0'
  const boxes = BOXES[shot] ?? []
  const c = t.cameras

  // Nothing happens until someone is watching.
  useEffect(() => {
    if (!inView || step !== 0) return
    const wait = setTimeout(() => setStep(1), touched ? 700 : 4200)
    return () => clearTimeout(wait)
  }, [inView, step, touched])

  // She only moves while the camera that sees her is on screen.
  useEffect(() => {
    if (!inView || lost || step === 0 || now.cam !== cam) return
    const wait = setTimeout(() => {
      setGlitch((g) => g + 1)
      if (step === NIGHT.length - 1) {
        setLost(true)
        onSeen()
      } else setStep(step + 1)
    }, step === 1 ? 1500 : 2600)
    return () => clearTimeout(wait)
  }, [inView, lost, step, cam, now.cam, onSeen])

  const pick = useCallback((i: number) => {
    setTouched(true)
    setCam(i)
    setGlitch((g) => g + 1)
  }, [])

  useEffect(() => {
    if (!inView || lost) return
    const onKey = (e: KeyboardEvent) => {
      const n = Number(e.key) - 1
      if (n >= 0 && n < 4 && !e.metaKey && !e.ctrlKey && !e.altKey) pick(n)
    }
    addEventListener('keydown', onKey)
    return () => removeEventListener('keydown', onKey)
  }, [inView, lost, pick])

  const reset = () => {
    setLost(false)
    setStep(0)
    setCam(1)
    setTouched(false)
    setGlitch((g) => g + 1)
  }

  const alert = !lost && now.cam >= 0 && now.cam !== cam ? now.cam : -1
  return (
    <section className="stretch cams" id="cameras" ref={ref} data-time="1:47 AM">
      <div className="stretch__in">
        <h2>{c.title}</h2>
        <p className="cams__body">{c.body}</p>
        <div className="cctv">
          <div className="cctv__main">
            {lost ? (
              <div className="cctv__lost">
                <p>{c.lost}</p>
                <p>{c.after}</p>
                <button type="button" className="plate" onClick={reset}>{c.reconnect}</button>
              </div>
            ) : (
              <>
                <img src={feed(shot)} alt="" width="960" height="540" />
                {boxes.map((b, i) => (
                  <span key={i} className="person" style={{ left: `${b[0] * 100}%`, top: `${b[1] * 100}%`, width: `${b[2] * 100}%`, height: `${b[3] * 100}%` }}>
                    <b>PERSON 0.97</b>
                  </span>
                ))}
              </>
            )}
            <Noise live={inView} glitch={glitch} lost={lost} />
            {!lost && (
              <div className="osd" aria-hidden="true">
                <span>CAM {cam + 1} {c.names[cam]?.toUpperCase()}</span>
                <LocalClock live={inView} />
                <span className={boxes.length > (cam === 3 ? 1 : 0) ? 'osd__hot' : ''}>{c.people}: {boxes.length}</span>
                {alert >= 0 && <span className="osd__alert">{c.motion} {alert + 1}</span>}
              </div>
            )}
          </div>
          <div className="cctv__pick" role="group" aria-label={c.pick}>
            {CAMS.map((i) => (
              <button key={i} type="button" disabled={lost} aria-pressed={i === cam} className={i === alert ? 'is-alert' : ''} onClick={() => pick(i)}>
                <img src={feed(now.shots[i] ?? 'cam2_0')} alt="" width="960" height="540" loading="lazy" />
                <span>{i + 1}. {c.names[i]}</span>
              </button>
            ))}
          </div>
          <p className="sr" aria-live="polite">
            {lost ? `${c.lost}. ${c.after}` : inView ? c.live(cam + 1, c.names[cam] ?? '', boxes.length) : ''}
          </p>
        </div>
      </div>
    </section>
  )
}

function LocalClock({ live }: { live: boolean }) {
  const [d, setD] = useState(() => new Date())
  useEffect(() => {
    if (!live) return
    const tick = setInterval(() => setD(new Date()), 1000)
    return () => clearInterval(tick)
  }, [live])
  return <span className="osd__time">{d.toLocaleTimeString('en-US')}</span>
}

/** Video noise, drawn small and scaled up. Bursts to full static on every camera change. */
function Noise({ live, glitch, lost }: { live: boolean; glitch: number; lost: boolean }) {
  const ref = useRef<HTMLCanvasElement>(null)
  const burst = useRef(0)
  useEffect(() => {
    burst.current = 1
  }, [glitch])
  useEffect(() => {
    const g = ref.current?.getContext('2d')
    if (!g || !live) return
    const { width: w, height: h } = g.canvas
    const px = g.createImageData(w, h)
    const draw = () => {
      const a = lost ? 150 : 26 + burst.current * 210
      for (let i = 0; i < px.data.length; i += 4) {
        const v = Math.random() * 235
        px.data[i] = v
        px.data[i + 1] = v
        px.data[i + 2] = v
        px.data[i + 3] = a
      }
      g.putImageData(px, 0, 0)
      burst.current = Math.max(0, burst.current - 0.22)
    }
    draw()
    if (prefersReducedMotion()) {
      burst.current = 0
      draw()
      return
    }
    const t = setInterval(draw, 70)
    return () => clearInterval(t)
  }, [live, lost])
  return <canvas ref={ref} className="noise" width="240" height="135" aria-hidden="true" />
}
