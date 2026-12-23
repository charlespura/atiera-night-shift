import { useEffect, useState } from 'react'

const REPO = 'charlespura/atiera-night-shift'
const TAG = 'v1.0.0'

export interface Build {
  url: string
  size: string
  ready: boolean
}
export interface Release {
  windows: Build
  mac: Build
  /** True once GitHub confirms anyone can open the repository. Links to it stay hidden until then. */
  open: boolean
}

const FILES = {
  windows: { name: 'ATIERA_Night_Shift_Setup.exe', size: '90 MB' },
  mac: { name: 'ATIERA_Night_Shift_Mac.zip', size: '122 MB' },
} as const

const build = (key: keyof typeof FILES, ready: boolean, size?: string): Build => ({
  url: `https://github.com/${REPO}/releases/download/${TAG}/${FILES[key].name}`,
  size: size ?? FILES[key].size,
  ready,
})

const mb = (bytes: number) => `${Math.round(bytes / 1024 / 1024)} MB`

interface ApiAsset {
  name: string
  size: number
}

/**
 * Asks GitHub whether the files are really there, so a button never leads to a 404.
 * If GitHub can't be reached or is rate limiting, the links stay on: they most likely work.
 */
export function useRelease(): Release {
  const [release, setRelease] = useState<Release>({ windows: build('windows', true), mac: build('mac', true), open: false })
  useEffect(() => {
    const stop = new AbortController()
    fetch(`https://api.github.com/repos/${REPO}/releases/tags/${TAG}`, { signal: stop.signal })
      .then(async (r) => {
        if (r.status === 404) return { assets: [] as ApiAsset[] }
        if (!r.ok) throw new Error(String(r.status))
        return (await r.json()) as { assets: ApiAsset[] }
      })
      .then(({ assets }) => {
        const find = (key: keyof typeof FILES) => {
          const a = assets.find((x) => x.name === FILES[key].name)
          return build(key, Boolean(a), a && mb(a.size))
        }
        setRelease((r) => ({ ...r, windows: find('windows'), mac: find('mac') }))
      })
      .catch(() => {})
    fetch(`https://api.github.com/repos/${REPO}`, { signal: stop.signal })
      .then((r) => r.ok && setRelease((old) => ({ ...old, open: true })))
      .catch(() => {})
    return () => stop.abort()
  }, [])
  return release
}
