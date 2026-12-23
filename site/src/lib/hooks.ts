import { useCallback, useEffect, useRef, useState, type RefObject } from 'react'
import type { Lang } from '../content'

export const media = (file: string) => `${import.meta.env.BASE_URL}media/${file}`

export const prefersReducedMotion = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches

/** Language: ?lang=, then the last choice, then the browser. */
export function useLang(): [Lang, (l: Lang) => void] {
  const [lang, setLang] = useState<Lang>(() => {
    const asked = new URLSearchParams(location.search).get('lang')
    if (asked === 'en' || asked === 'fil') return asked
    try {
      const saved = localStorage.getItem('lang')
      if (saved === 'en' || saved === 'fil') return saved
    } catch {
      /* storage can be blocked; fall through */
    }
    return /^(fil|tl)\b/i.test(navigator.language) ? 'fil' : 'en'
  })
  useEffect(() => {
    document.documentElement.lang = lang
  }, [lang])
  const choose = useCallback((l: Lang) => {
    setLang(l)
    const url = new URL(location.href)
    if (url.searchParams.has('lang')) {
      url.searchParams.delete('lang')
      history.replaceState(null, '', url)
    }
    try {
      localStorage.setItem('lang', l)
    } catch {
      /* the choice still works for this visit */
    }
  }, [])
  return [lang, choose]
}

export type Os = 'windows' | 'mac' | 'other'

export function detectOs(): Os {
  const ua = navigator.userAgent
  if (/Android|iPhone|iPad|iPod/i.test(ua)) return 'other'
  // iPads report themselves as Macs, but Macs have no touch screen
  if (/Mac/i.test(ua)) return navigator.maxTouchPoints > 1 ? 'other' : 'mac'
  if (/Windows/i.test(ua)) return 'windows'
  return 'other'
}

export function useInView<T extends Element>(rootMargin = '0px'): [RefObject<T | null>, boolean] {
  const ref = useRef<T>(null)
  const [inView, setInView] = useState(false)
  useEffect(() => {
    const el = ref.current
    if (!el) return
    const io = new IntersectionObserver(([e]) => setInView(e?.isIntersecting ?? false), { rootMargin })
    io.observe(el)
    return () => io.disconnect()
  }, [rootMargin])
  return [ref, inView]
}
