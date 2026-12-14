import React from 'react';
import PlaceholderPage from '../components/PlaceholderPage';
import { LinkIcon } from '../components/Icons';

const Links = () => (
  <PlaceholderPage
    eyebrow="Links"
    title="Favourite"
    accent="corners of the web"
    lede="Bookmarks worth keeping close."
    Icon={LinkIcon}
    emptyTitle="No links saved yet"
    emptyText="Saved links will appear here soon."
  />
);

export default Links;
