// Lint for the TypeScript packages, the docs site and the repository scripts.
// Prettier owns the layout: eslint-config-prettier turns those rules off.
import js from '@eslint/js';
import prettier from 'eslint-config-prettier/flat';
import globals from 'globals';
import tseslint from 'typescript-eslint';

export default tseslint.config(
  {
    ignores: [
      '**/node_modules/',
      '**/build/',
      '**/build-test/',
      '**/dist/',
      'docs-site/.docusaurus/',
      'docs-site/static/',
    ],
  },
  js.configs.recommended,
  {
    files: ['**/*.{ts,tsx}'],
    extends: [tseslint.configs.recommended],
    rules: {
      // A leading underscore marks a value that is left out on purpose.
      '@typescript-eslint/no-unused-vars': [
        'error',
        { varsIgnorePattern: '^_', argsIgnorePattern: '^_', caughtErrorsIgnorePattern: '^_' },
      ],
    },
  },
  {
    files: ['**/*.{js,mjs,jsx,ts,tsx}'],
    languageOptions: { globals: globals.node, parserOptions: { ecmaFeatures: { jsx: true } } },
  },
  { files: ['docs-site/src/**'], languageOptions: { globals: globals.browser } },
  // Tests match aligned columns of command output, space by space.
  { files: ['**/test/**'], rules: { 'no-regex-spaces': 'off' } },
  prettier,
);
