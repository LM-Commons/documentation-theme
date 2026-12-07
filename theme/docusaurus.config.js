// @ts-check
// `@type` JSDoc annotations allow editor autocompletion and type checking
// (when paired with `@ts-check`).
// There are various equivalent ways to declare your Docusaurus config.
// See: https://docusaurus.io/docs/api/docusaurus-config

import fs from 'fs';
import path from 'path';
import {fileURLToPath} from 'url';
import {themes as prismThemes} from 'prism-react-renderer';
import {packageConfig} from "./projectConfig";
import {discordURL} from "./discordUrl";

// This runs in Node.js - Don't use client-side code here (browser APIs, JSX...)

// Add a Changelog navbar link only when docs/changelog.md exists (any case, e.g. CHANGELOG.md
// as copied by scripts/copy-changelog.js). The doc id is the file name without its extension.
const docsDir = path.join(path.dirname(fileURLToPath(import.meta.url)), 'docs');
const changelogFile = fs.existsSync(docsDir)
  ? fs.readdirSync(docsDir).find((file) => file.toLowerCase() === 'changelog.md')
  : undefined;
const changelogNavItems = changelogFile
  ? [{type: 'doc', docId: path.parse(changelogFile).name, label: 'Changelog', position: 'right'}]
  : [];

/** @type {import('@docusaurus/types').Config} */
const config = {
  title: packageConfig.title,
  tagline: packageConfig.tagline,
  favicon: 'img/favicon.ico',

  // Future flags, see https://docusaurus.io/docs/api/docusaurus-config#future
  future: {
    v4: true, // Improve compatibility with the upcoming Docusaurus v4
  },

  // Set the production url of your site here
  url: 'https://lm-commons.github.io',
  // Set the /<baseUrl>/ pathname under which your site is served
  // For GitHub pages deployment, it is often '/<projectName>/'
  baseUrl: '/'+packageConfig.packageName,

  // GitHub pages deployment config.
  // If you aren't using GitHub pages, you don't need these.
  organizationName: 'lm-commons',
  projectName: packageConfig.projectName,
  trailingSlash: false,

  onBrokenLinks: 'throw',

  // Even if you don't use internationalization, you can use this field to set
  // useful metadata like html lang. For example, if your site is Chinese, you
  // may want to replace "en" with "zh-Hans".
  i18n: {
    defaultLocale: 'en',
    locales: ['en'],
  },
  "markdown": {
        hooks:
            {
                onBrokenMarkdownLinks: 'warn',
            },
    },

  presets: [
    [
      'classic',
      /** @type {import('@docusaurus/preset-classic').Options} */
      ({
        docs: {
          sidebarPath: './sidebars.js',
          // Please change this to your repo.
          // Remove this to remove the "edit this page" links.
          editUrl:
              'https://github.com/lm-commons/'+packageConfig.projectName+'/tree/master/docs/',
        },
        blog: {
          showReadingTime: true,
          feedOptions: {
            type: ['rss', 'atom'],
            xslt: true,
          },
          // Please change this to your repo.
          // Remove this to remove the "edit this page" links.
          editUrl:
            'https://github.com/lm-commons/'+packageConfig.projectName+'/tree/master/',
          // Useful options to enforce blogging best practices
          onInlineTags: 'warn',
          onInlineAuthors: 'warn',
          onUntruncatedBlogPosts: 'warn',
        },
        theme: {
          customCss: './src/css/custom.css',
        },
        googleTagManager: {
          containerId: 'GTM-5PVZSCQ6'
        },
      }),
    ],
  ],

  themeConfig:
    /** @type {import('@docusaurus/preset-classic').ThemeConfig} */
    ({
      // Replace with your project's social card
      image: 'img/LMC-logo.png',
      colorMode: {
        respectPrefersColorScheme: true,
      },
      navbar: {
        title: packageConfig.packageName,
        logo: {
          alt: packageConfig.packageName,
          src: 'img/LMC-logo.png',
        },
        items: [
          {
            type: 'docSidebar',
            sidebarId: 'documentationSidebar',
            position: 'left',
            label: 'Docs',
          },
//          {to: '/blog', label: 'Blog', position: 'left'},
          ...changelogNavItems,
            {
                href: 'https://lm-commons.github.io',
                label: 'LM-Commons',
                position: 'right',
            },
          {
            href: 'https://github.com/lm-commons/'+packageConfig.projectName,
            label: 'GitHub',
            position: 'right',
          },
        ],
      },
      footer: {
        style: 'dark',
        links: [
          {
            title: 'Community',
            items: [
              {
                label: 'Discord',
                to: discordURL,
              },
            ],
          },
          {
            title: 'More',
            items: [
              {
                label: 'GitHub',
                href: `https://github.com/lm-commons/${packageConfig.projectName}`,
              },
            ],
          },
          {
            title: 'Other',
            items: [
              {
                label: 'Disclaimer',
                to: 'disclaimer',
              },
              {
                label: 'Privacy',
                to: 'privacy',
              },
              {
                label: 'Cookies Policy',
                to: 'cookies-policy',
              },
            ],
          }
        ],
        copyright: `Copyright © ${new Date().getFullYear()} LM-Commons Organization. Built with Docusaurus.`,
      },
      prism: {
        theme: prismThemes.github,
        darkTheme: prismThemes.dracula,
        additionalLanguages: ['bash', 'json', 'php']
      },
    }),
};

export default config;
