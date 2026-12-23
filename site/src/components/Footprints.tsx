import { useEffect, useRef, useState } from 'react'
import { media, prefersReducedMotion } from '../lib/hooks'

/**
 * Wet footprints on the carpet runner. They follow the scroll,
 * and when the visitor stops, whoever it is takes a few more steps alone.
 */
export function Footprints() {
  const box = useRef<HTMLDivElement>(null)
  const [count, setCount] = useState(0)
  const [stride, setStride] = useState(112)

  useEffect(() => {
    const el = box.current
    if (!el) return
    const ro = new ResizeObserver(() => {
      const s = innerWidth < 860 ? 78 : 112
      setStride(s)
      setCount(Math.max(0, Math.floor(el.offsetHeight / s) - 1))
    })
    ro.observe(el)
    return () => ro.disconnect()
  }, [])

  useEffect(() => {
    const el = box.current
    if (!el || count === 0) return
    const prints = [...el.children] as HTMLElement[]
    if (prefersReducedMotion()) {
      prints.forEach((p) => p.classList.add('is-wet'))
      return
    }
    let shown = 0
    let extra = 0
    let frame = 0
    let idle = 0
    const paint = () => {
      frame = 0
      const reach = innerHeight * 0.62 - el.getBoundingClientRect().top
      const limit = Math.floor((innerHeight - 90 - el.getBoundingClientRect().top) / stride)
      const want = Math.min(count, Math.max(0, Math.min(Math.floor(reach / stride) + extra, limit)))
      for (let i = Math.min(want, shown); i < Math.max(want, shown); i++) prints[i]?.classList.toggle('is-wet', i < want)
      shown = want
    }
    const walk = () => {
      extra++
      paint()
    }
    const rest = () => {
      clearInterval(idle)
      idle = window.setInterval(walk, 1500)
    }
    let settle = 0
    const onScroll = () => {
      clearInterval(idle)
      clearTimeout(settle)
      extra = 0
      settle = window.setTimeout(rest, 2600)
      frame ||= requestAnimationFrame(paint)
    }
    onScroll()
    addEventListener('scroll', onScroll, { passive: true })
    return () => {
      removeEventListener('scroll', onScroll)
      cancelAnimationFrame(frame)
      clearInterval(idle)
      clearTimeout(settle)
    }
  }, [count, stride])

  return (
    <div className="prints" ref={box} aria-hidden="true" style={{ '--print': `url(${media('footprints.webp')})` } as React.CSSProperties}>
      {Array.from({ length: count }, (_, i) => (
        <i key={i} className={i % 2 ? 'print print--r' : 'print'} style={{ top: i * stride + 30, rotate: `${180 + ((i * 37) % 9) - 4}deg` }} />
      ))}
    </div>
  )
}
