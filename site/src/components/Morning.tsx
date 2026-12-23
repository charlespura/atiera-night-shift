import { LINKS, type Content } from '../content'
import { media } from '../lib/hooks'

export function Morning({ t, open }: { t: Content; open: boolean }) {
  const m = t.morning
  return (
    <footer className="morning" data-time="6:00 AM">
      <img className="morning__lobby" src={media('morning.webp')} alt={m.alt} loading="lazy" />
      <div className="morning__in">
        <h2>{m.title}</h2>
        <div className="morning__say">
          {m.body.map((p) => (
            <p key={p}>{p}</p>
          ))}
          <ul className="morning__projects">
            {m.projects.map((p) => (
              <li key={p.name}>
                <a href={p.href}>{p.name}</a> {p.text}
              </li>
            ))}
          </ul>
        </div>
        <ul className="morning__links">
          {open && <li><a href={LINKS.repo}>{m.links.source}</a></li>}
          <li><a href={LINKS.portfolio}>{m.links.portfolio}</a></li>
        </ul>
        <p className="morning__credits">
          {m.credits.before}
          <a href={LINKS.ccby}>{m.credits.license}</a>
          {m.credits.after}
          <a href={LINKS.assets}>{m.credits.assets}</a>.
        </p>
      </div>
    </footer>
  )
}
