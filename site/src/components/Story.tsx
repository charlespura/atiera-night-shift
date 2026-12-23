import type { Content } from '../content'
import { media } from '../lib/hooks'

export function Story({ t }: { t: Content }) {
  const { note } = t.story
  return (
    <section className="stretch story" data-time="11:58 PM">
      <img className="sconce sconce--l" src={media('sconce.webp')} alt="" loading="lazy" />
      <img className="sconce sconce--r" src={media('sconce.webp')} alt="" loading="lazy" />
      <div className="stretch__in">
        <figure className="note">
          <figcaption>{note.heading}</figcaption>
          {note.lines.map((l) => (
            <p key={l}>{l}</p>
          ))}
          <p className="note__sign">{note.signed}</p>
        </figure>
        <div className="story__say">
          <h2>{t.story.title}</h2>
          {t.story.body.map((p) => (
            <p key={p}>{p}</p>
          ))}
        </div>
        <div className="frame" id="trailer">
          <video controls preload="none" playsInline poster={media('trailer.webp')} aria-label={t.story.trailerLabel}>
            <source src={media('trailer.mp4')} type="video/mp4" />
          </video>
        </div>
      </div>
      <div className="wainscot" aria-hidden="true" />
    </section>
  )
}
