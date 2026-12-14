import React from 'react';
import PlaceholderPage from '../components/PlaceholderPage';
import { CheckIcon } from '../components/Icons';

const ToDo = () => (
  <PlaceholderPage
    eyebrow="To-Do"
    title="Today’s"
    accent="intentions"
    lede="A quiet list of what matters today — nothing more."
    Icon={CheckIcon}
    emptyTitle="A clear slate"
    emptyText="Your to-do list is coming soon. For now, enjoy the empty space."
  />
);

export default ToDo;
