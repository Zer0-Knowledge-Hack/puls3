export const OPEN_SEARCH_EVENT = 'puls3:search';

export const openSearch = () => window.dispatchEvent(new Event(OPEN_SEARCH_EVENT));
