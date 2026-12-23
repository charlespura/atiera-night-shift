import { useCallback, useState } from 'react'
import { Cameras } from './components/Cameras'
import { CheckIn } from './components/CheckIn'
import { Footprints } from './components/Footprints'
import { FrontDesk } from './components/FrontDesk'
import { Hero } from './components/Hero'
import { Morning } from './components/Morning'
import { Nav } from './components/Nav'
import { Nights } from './components/Nights'
import { Story } from './components/Story'
import { CONTENT } from './content'
import { media, useLang } from './lib/hooks'
import { useRelease } from './lib/release'

export function App() {
  const [lang, setLang] = useLang()
  const release = useRelease()
  const [haunted, setHaunted] = useState(false)
  const onSeen = useCallback(() => setHaunted(true), [])
  const t = CONTENT[lang]
  const textures = {
    '--carpet': `url(${media('carpet.webp')})`,
    '--wallpaper': `url(${media('wallpaper.webp')})`,
    '--carpet-2': `url(${media('carpet-2.webp')})`,
    '--wallpaper-2': `url(${media('wallpaper-2.webp')})`,
    '--lift': `url(${media('lift-frame.webp')})`,
    '--walnut-tex': `url(${media('walnut.webp')})`,
    '--wainscot': `url(${media('wainscot.webp')})`,
  } as React.CSSProperties

  return (
    <div style={textures}>
      <a className="skip" href="#check-in">{t.skip}</a>
      <Nav open={release.open} t={t} lang={lang} setLang={setLang} />
      <main>
        <Hero t={t} release={release} haunted={haunted} />
        <div className="corridor">
          <div className="runner" aria-hidden="true" />
          <Footprints />
          <Story t={t} />
          <FrontDesk t={t} />
          <Cameras t={t} onSeen={onSeen} />
          <Nights t={t} />
        </div>
        <CheckIn t={t} release={release} />
      </main>
      <Morning t={t} open={release.open} />
    </div>
  )
}
