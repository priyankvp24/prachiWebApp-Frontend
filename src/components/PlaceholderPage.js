import React from 'react';

function PlaceholderPage({ eyebrow, title, accent, lede, Icon, emptyTitle, emptyText }) {
  return (
    <div className="page-inner">
      <p className="eyebrow reveal" style={{ '--i': 0 }}>{eyebrow}</p>
      <h1 className="page-title reveal" style={{ '--i': 1 }}>
        {title} <em>{accent}</em>
      </h1>
      <p className="page-lede reveal" style={{ '--i': 2 }}>{lede}</p>
      <div className="card empty-state reveal" style={{ '--i': 3 }}>
        <div className="empty-icon"><Icon /></div>
        <h2>{emptyTitle}</h2>
        <p>{emptyText}</p>
      </div>
    </div>
  );
}

export default PlaceholderPage;
