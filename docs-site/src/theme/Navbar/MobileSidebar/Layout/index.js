// The compact drawer of D02: one panel with the language switcher, the section
// links, the current section's items and "Open the app". Docusaurus shows these
// in two sliding menus.
import { ThemeClassNames, useThemeConfig } from '@docusaurus/theme-common';
import { useNavbarMobileSidebar, useNavbarSecondaryMenu } from '@docusaurus/theme-common/internal';
import NavbarItem from '@theme/NavbarItem';

export default function NavbarMobileSidebarLayout({ header }) {
  const { items } = useThemeConfig().navbar;
  const sidebar = useNavbarMobileSidebar();
  const { content } = useNavbarSecondaryMenu();
  const render = (item) => (
    <NavbarItem mobile {...item} key={item.label ?? item.type} onClick={() => sidebar.toggle()} />
  );
  const locale = items.find((item) => item.type === 'localeDropdown');
  const sections = items.filter((item) => item.to);
  const app = items.find((item) => item.className?.includes('p3-button'));
  return (
    <div className={`${ThemeClassNames.layout.navbar.mobileSidebar.container} navbar-sidebar`}>
      {header}
      <div className="p3-drawer menu">
        {locale && (
          <ul className="menu__list p3-drawer__locale">
            <NavbarItem mobile {...locale} />
          </ul>
        )}
        <ul className="menu__list p3-drawer__sections">{sections.map(render)}</ul>
        {content}
        {app && <ul className="menu__list p3-drawer__app">{render(app)}</ul>}
      </div>
    </div>
  );
}
