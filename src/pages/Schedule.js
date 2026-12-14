import React from 'react';
import PlaceholderPage from '../components/PlaceholderPage';
import { CalendarIcon } from '../components/Icons';

const Schedule = () => (
  <PlaceholderPage
    eyebrow="Schedule"
    title="The shape of"
    accent="the week"
    lede="Classes, clinic hours and everything in between, in one calm view."
    Icon={CalendarIcon}
    emptyTitle="Nothing scheduled yet"
    emptyText="Your calendar will live here soon."
  />
);

export default Schedule;
