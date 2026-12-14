import React, { useCallback, useEffect, useState } from 'react';
import { flushSync } from 'react-dom';
import { BrowserRouter as Router, Routes, Route, useLocation, useNavigate } from 'react-router-dom';
import Home from './pages/Home';
import Garden from './pages/Garden';
import ToDo from './pages/ToDo';
import Schedule from './pages/Schedule';
import Links from './pages/Links';
import ICloudGallery from './pages/ICloudGallery';
import { HomeIcon, LeafIcon, CheckIcon, CalendarIcon, LinkIcon, PhotoIcon } from './components/Icons';

const NAV = [
  { to: '/',         label: 'Home',     Icon: HomeIcon },
  { to: '/garden',   label: 'Garden',   Icon: LeafIcon },
  { to: '/todo',     label: 'To-Do',    Icon: CheckIcon },
  { to: '/schedule', label: 'Schedule', Icon: CalendarIcon },
  { to: '/links',    label: 'Links',    Icon: LinkIcon },
  { to: '/gallery',  label: 'Gallery',  Icon: PhotoIcon },
];

const routeKey = (path) => (path === '/' ? 'home' : path.split('/')[1] || 'home');

// Navigate inside a View Transition when the browser supports it, so the
// outgoing page dissolves, the incoming one settles in, and the nav pill
// glides between tabs.
function useGracefulNavigate() {
  const navigate = useNavigate();
  return useCallback((to) => {
    const reduce = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
    if (!document.startViewTransition || reduce) {
      navigate(to);
      window.scrollTo(0, 0);
      return;
    }
    // backdrop-filter snapshots as a hard-edged box, so pause it mid-transition
    const root = document.documentElement;
    root.classList.add('is-transitioning');
    const vt = document.startViewTransition(() => {
      flushSync(() => navigate(to));
      window.scrollTo(0, 0);
    });
    vt.finished.finally(() => root.classList.remove('is-transitioning'));
  }, [navigate]);
}

function NavLink({ to, label, Icon, active, go, isBrand }) {
  const onClick = (e) => {
    if (e.defaultPrevented || e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
    e.preventDefault();
    if (!active) go(to);
  };
  if (isBrand) {
    return (
      <a href={to} className="nav-brand" onClick={onClick}>
        Prachi <span>Pati</span>
      </a>
    );
  }
  return (
    <a href={to} className={`nav-link${active ? ' active' : ''}`} onClick={onClick} aria-current={active ? 'page' : undefined}>
      {active && <span className="nav-pill" aria-hidden="true" />}
      <Icon />
      <span className="nav-link-label">{label}</span>
    </a>
  );
}

function Shell() {
  const location = useLocation();
  const go = useGracefulNavigate();
  const key = routeKey(location.pathname);
  const [focusing, setFocusing] = useState(false);

  // The garden reports when a focus session is running so the whole
  // shell can deepen its colour.
  useEffect(() => {
    const onFocus = (e) => setFocusing(!!e.detail);
    window.addEventListener('garden:focus', onFocus);
    return () => window.removeEventListener('garden:focus', onFocus);
  }, []);

  useEffect(() => {
    const titles = { home: 'Prachi Pati', garden: 'Garden · Prachi Pati', todo: 'To-Do · Prachi Pati',
      schedule: 'Schedule · Prachi Pati', links: 'Links · Prachi Pati', gallery: 'Gallery · Prachi Pati' };
    document.title = titles[key] || 'Prachi Pati';
  }, [key]);

  return (
    <div className="shell" data-route={key} data-focus={key === 'garden' && focusing ? 'true' : 'false'}>
      <nav className="nav" aria-label="Primary">
        <NavLink to="/" isBrand active={key === 'home'} go={go} />
        <div className="nav-links">
          {NAV.slice(1).map((item) => (
            <NavLink key={item.to} {...item} active={routeKey(item.to) === key} go={go} />
          ))}
        </div>
      </nav>
      <main className="page" key={location.pathname}>
        <Routes location={location}>
          <Route path="/" element={<Home />} />
          <Route path="/garden" element={<Garden />} />
          <Route path="/todo" element={<ToDo />} />
          <Route path="/schedule" element={<Schedule />} />
          <Route path="/links" element={<Links />} />
          <Route path="/gallery" element={<ICloudGallery />} />
        </Routes>
      </main>
    </div>
  );
}

function Main() {
  return (
    <Router>
      <Shell />
    </Router>
  );
}

export default Main;
