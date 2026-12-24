import {logosCode} from './src/lib/prismThemes';
import docBanners from './plugins/doc-banners/remark.js';
import type {Config} from '@docusaurus/types';
import type * as Preset from '@docusaurus/preset-classic';
import type * as PluginClientRedirects from '@docusaurus/plugin-client-redirects';

// This runs in Node.js - Don't use client-side code here (browser APIs, JSX...)

const config: Config = {
  title: 'Logos documentation',
  tagline: 'Guides and references for the Logos stack.',
  favicon: 'img/favicon.png',

  // Light/dark favicon swap, matching docs.logos.co's own <link rel="icon">
  // pair (Docusaurus's `favicon` config field only takes one static file).
  headTags: [
    {
      tagName: 'link',
      attributes: {
        rel: 'icon',
        href: '/img/favicon.png',
        media: '(prefers-color-scheme: light)',
      },
    },
    {
      tagName: 'link',
      attributes: {
        rel: 'icon',
        href: '/img/favicon-dark.png',
        media: '(prefers-color-scheme: dark)',
      },
    },
    // Preload the Rhymes Display headline font, as logos.co does, so titles
    // don't flash in the fallback serif. It is served by logos.co rather than
    // this public repo for licensing reasons; see the @font-face note in
    // src/css/custom.css and keep the two URLs in sync.
    {
      tagName: 'link',
      attributes: {
        rel: 'preload',
        href: 'https://logos.co/_next/static/media/6be45a1297e41e4c-s.p.woff2',
        as: 'font',
        type: 'font/woff2',
        crossorigin: 'anonymous',
      },
    },
    // Before first paint, apply the reader's saved assistant for the page
    // actions' "Open in" button (src/components/PageActions), so it does not
    // flicker from the default.
    {
      tagName: 'script',
      attributes: {},
      innerHTML:
        "try{var a=localStorage.getItem('logos-docs:assistant');if(a)document.documentElement.dataset.assistant=a}catch(e){}",
    },
  ],

  // Umami analytics, injected after the page's `load` event so the analytics
  // host can never delay page loads.
  clientModules: ['./src/clientModules/umami.js'],

  future: {
    v4: true, // Improve compatibility with the upcoming Docusaurus v4
  },

  url: 'https://docs.logos.co',
  baseUrl: '/',

  // GitHub pages deployment config.
  organizationName: 'logos-co',
  projectName: 'logos-docs',

  onBrokenLinks: 'throw',

  markdown: {
    mermaid: true,
    hooks: {
      onBrokenMarkdownLinks: 'throw',
    },
  },

  i18n: {
    defaultLocale: 'en',
    locales: ['en'],
  },

  themes: ['@docusaurus/theme-mermaid'],

  presets: [
    [
      'classic',
      {
        docs: {
          path: 'docs',
          routeBasePath: '/',
          sidebarPath: './sidebars.ts',
          editUrl: 'https://github.com/logos-co/logos-docs/tree/main/',
          // Banner image under each page's title; see plugins/doc-banners.
          remarkPlugins: [docBanners],
        },
        blog: false,
        theme: {
          customCss: './src/css/custom.css',
        },
      } satisfies Preset.Options,
    ],
  ],

  plugins: [
    // Markdown pages, llms.txt indexes and the AGENTS.md block for coding
    // agents. See plugins/agent-ready/index.js.
    './plugins/agent-ready',
    // Hover previews for internal links (src/theme/MDXComponents/A).
    './plugins/link-previews',
    // Prerequisite graph between procedures: the diagram on
    // /get-started/choose-your-path, and a build failure when a prerequisite's
    // "Next steps" section doesn't link back. See plugins/tech-tree.
    './plugins/tech-tree',
    [
      '@docusaurus/plugin-client-redirects',
      {
        // Legacy GitBook URLs from the run-an-app / run-a-node / build-an-app
        // aggregator spaces, which duplicated pages that physically live
        // under other spaces. Those spaces no longer have their own copy of
        // the content (see sidebars.ts), so old links need to redirect to
        // the canonical (naturally nested, no slug override) page instead.
        redirects: [
          // The procedure tech tree was renamed Choose your path.
          {
            from: '/get-started/tech-tree',
            to: '/get-started/choose-your-path',
          },
          // Integrate Logos became the Build an app landing page.
          {
            from: '/build-an-app/integrate-logos',
            to: '/build-an-app',
          },
          // The Basecamp section's landing page was a generated index of its
          // two pages; the navbar now opens Install Logos Basecamp directly.
          {
            from: '/basecamp',
            to: '/basecamp/install-logos-basecamp',
          },
          // run-an-app (-> basecamp / blockchain / lez)
          {
            from: '/run-an-app',
            to: '/basecamp/install-logos-basecamp',
          },
          {
            from: '/run-an-app/basecamp/install-logos-basecamp',
            to: '/basecamp/install-logos-basecamp',
          },
          {
            from: '/run-an-app/basecamp/readme',
            to: '/basecamp/install-logos-basecamp',
          },
          {
            from: '/run-an-app/blockchain-ui-app/build-and-run-logos-blockchain-node-app-ui',
            to: '/blockchain/get-started/run-blockchain-node-from-basecamp',
          },
          {
            from: '/run-an-app/blockchain-ui-app/move-assets-using-logos-blockchain-app',
            to: '/blockchain/transfer-tokens/move-blockchain-assets-on-basecamp',
          },
          {
            from: '/run-an-app/blockchain-ui-app/bridge-assets-from-logos-blockchain-to-zone-using-app',
            to: '/blockchain/transfer-tokens/bridge-assets-from-logos-blockchain-to-zone-on-basecamp',
          },
          {
            from: '/run-an-app/blockchain-ui-app/claim-leader-rewards-in-logos-blockchain-ui-app',
            to: '/blockchain/get-started/claim-leader-rewards-in-basecamp',
          },
          {
            from: '/run-an-app/blockchain-ui-app/readme',
            to: '/blockchain/get-started/run-blockchain-node-from-basecamp',
          },
          {
            from: '/run-an-app/lez-wallet-ui/run-lez-wallet-ui-and-initiate-native-token-transfers',
            to: '/lez/get-started/run-lez-app-initiate-native-token-transfers',
          },
          {
            from: '/run-an-app/lez-wallet-ui/readme',
            to: '/lez/get-started/run-lez-app-initiate-native-token-transfers',
          },
          // run-a-node (-> blockchain / messaging / storage)
          {
            from: '/run-a-node/blockchain-node/run-a-logos-blockchain-node-from-cli',
            to: '/blockchain/get-started/run-blockchain-node-from-cli',
          },
          {
            from: '/run-a-node/blockchain-node/readme',
            to: '/blockchain/get-started/run-blockchain-node-from-cli',
          },
          {
            from: '/run-a-node/delivery-node/run-logos-delivery-node',
            to: '/messaging/delivery/run-delivery-node-from-cli',
          },
          {
            from: '/run-a-node/delivery-node/readme',
            to: '/messaging/delivery/run-delivery-node-from-cli',
          },
          {
            from: '/run-a-node/storage-node/run-logos-storage-node',
            to: '/storage/get-started/run-storage-node-from-cli',
          },
          {
            from: '/run-a-node/storage-node/readme',
            to: '/storage/get-started/run-storage-node-from-cli',
          },
          // build-an-app (-> core)
          // Note: /build-an-app itself is NOT redirected — it's a real
          // generated-index page now (sidebars.ts), not a redirect target.
          {
            from: '/build-an-app/build-modules/build-and-run-a-logos-core-module',
            to: '/core/build-modules/build-and-run-a-logos-core-module',
          },
          {
            from: '/build-an-app/build-modules/wrap-a-c-library-as-a-logos-core-module',
            to: '/core/build-modules/wrap-a-c-library-as-a-logos-core-module',
          },
          {
            from: '/build-an-app/build-modules/build-a-logos-cpp-ui-module',
            to: '/core/build-modules/build-a-logos-cpp-ui-module',
          },
          {
            from: '/build-an-app/build-modules/install-and-load-a-module-in-logos-basecamp',
            to: '/basecamp/install-and-load-module-in-basecamp',
          },
          {
            from: '/build-an-app/build-modules/readme',
            to: '/core/build-modules/build-and-run-a-logos-core-module',
          },
          // Removed atomic swaps proof-of-concept walkthrough. Both of its
          // URLs are spoken in a published demo video and embedded in in-app
          // feedback links, so they keep landing on Basecamp's install page.
          {
            from: [
              '/basecamp/atomic-swaps-poc',
              '/basecamp/swap-eth-and-lez-tokens-in-logos-basecamp',
            ],
            to: '/basecamp/install-logos-basecamp',
          },
          // RLN pages moved from the LEZ section to Messaging.
          ...[
            'register-rln-membership-from-basecamp',
            'register-rln-membership-on-lez-with-delivery-node',
            'run-rln-membership-allocator',
          ].map((page) => ({from: `/lez/rln/${page}`, to: `/messaging/rln/${page}`})),
          // Removed Zone SDK tutorial (and its earlier `dapp` URL), superseded
          // by the Logos SQL guide.
          {
            from: [
              '/build-an-app/tutorials/build-app-with-logos-zone-sdk',
              '/build-an-app/tutorials/build-dapp-with-logos-zone-sdk',
            ],
            to: '/blockchain/logos-sql/build-application-with-logos-sql',
          },
          // Logos SQL guide's original slug.
          {
            from: '/blockchain/logos-sql/replicate-a-database',
            to: '/blockchain/logos-sql/build-application-with-logos-sql',
          },
          // Pages renamed or moved by the journey audit. Every previous path
          // keeps redirecting to the page's new home.
          {
            from: '/basecamp/install-and-load-a-module-in-logos-basecamp',
            to: '/basecamp/install-and-load-module-in-basecamp',
          },
          {
            from: '/blockchain/get-started/run-a-logos-blockchain-node-from-basecamp',
            to: '/blockchain/get-started/run-blockchain-node-from-basecamp',
          },
          {
            from: '/blockchain/get-started/run-a-logos-blockchain-node-from-cli',
            to: '/blockchain/get-started/run-blockchain-node-from-cli',
          },
          {
            from: '/blockchain/node-app/build-and-run-logos-blockchain-node-app-ui',
            to: '/blockchain/get-started/run-blockchain-node-from-basecamp',
          },
          {
            from: '/blockchain/node-app/move-assets-using-logos-blockchain-app',
            to: '/blockchain/transfer-tokens/move-blockchain-assets-on-basecamp',
          },
          {
            from: '/blockchain/node-app/bridge-assets-from-logos-blockchain-to-zone-using-app',
            to: '/blockchain/transfer-tokens/bridge-assets-from-logos-blockchain-to-zone-on-basecamp',
          },
          {
            from: '/blockchain/node-app/claim-leader-rewards-in-logos-blockchain-ui-app',
            to: '/blockchain/get-started/claim-leader-rewards-in-basecamp',
          },
          {
            from: '/lez/get-started/run-lez-wallet-ui-and-initiate-native-token-transfers',
            to: '/lez/get-started/run-lez-app-initiate-native-token-transfers',
          },
          {
            from: '/lez/get-started/run-lez-wallet-app-initiate-native-token-transfers',
            to: '/lez/get-started/run-lez-app-initiate-native-token-transfers',
          },
          // The plan-and-apply page was rewritten for the LEZ v0.4 actor model.
          {
            from: '/lez/programs/write-lez-program-with-plan-and-apply',
            to: '/lez/programs/write-lez-program-that-handles-messages',
          },
          {
            from: '/lez/transfer-tokens/create-and-transfer-custom-tokens-on-the-logos-execution-zone',
            to: '/lez/transfer-tokens/transfer-native-tokens-on-lez',
          },
          {
            from: '/lez/transfer-tokens/create-and-transfer-custom-tokens-on-lez',
            to: '/lez/transfer-tokens/transfer-native-tokens-on-lez',
          },
          {
            from: '/lez/transfer-tokens/transfer-native-tokens-on-the-logos-execution-zone',
            to: '/lez/transfer-tokens/transfer-native-tokens-on-lez',
          },
          {
            from: '/messaging/delivery/run-logos-delivery-node',
            to: '/messaging/delivery/run-delivery-node-from-cli',
          },
          {
            from: '/messaging/delivery/use-logos-delivery-module-api-from-app',
            to: '/messaging/delivery/use-delivery-module-api-in-app',
          },
          {
            from: '/storage/get-started/run-logos-storage-node',
            to: '/storage/get-started/run-storage-node-from-cli',
          },
          {
            from: '/storage/get-started/set-up-and-use-logos-storage-ui',
            to: '/storage/get-started/run-storage-node-from-basecamp',
          },
          {
            from: '/storage/get-started/run-mix-network-of-storage-nodes',
            to: '/mixnet/get-started/run-mix-network-of-storage-nodes',
          },
          // Removed pages: LEZ v0.4.0 dropped cross-zone messaging
          // (logos-execution-zone#1147), and Chat can't run over Mix.
          {
            from: '/lez/cross-zone/send-verified-messages-between-lez-zones',
            to: '/lez',
          },
          {
            from: '/mixnet/get-started/send-anonymised-messages-over-the-mix-network',
            to: '/mixnet/get-started/run-mix-network-of-storage-nodes',
          },
          // The fee procedures became the About LEZ transaction fees concept page.
          {
            from: '/lez/programs/calculate-fees-for-public-lez-transactions',
            to: '/lez/concepts/about-lez-transaction-fees',
          },
          {
            from: '/lez/programs/calculate-fees-for-privacy-preserving-lez-transactions',
            to: '/lez/concepts/about-lez-transaction-fees',
          },
          // Write and deploy an LEZ program with logos-scaffold was renamed.
          {
            from: '/lez/programs/write-and-deploy-lez-program-with-scaffold',
            to: '/lez/programs/develop-lez-program-with-scaffold',
          },
        ],
      } satisfies PluginClientRedirects.Options,
    ],
    [
      '@easyops-cn/docusaurus-search-local',
      {
        hashed: true,
        indexBlog: false,
        indexPages: true,
        // Exact matching only — no typo-tolerant fuzzy matching.
        fuzzyMatchingDistance: 0,
      },
    ],
  ],

  themeConfig: {
    image: 'img/social-card-v2.jpg',
    mermaid: {
      theme: {light: 'neutral', dark: 'dark'},
      options: {
        fontFamily: "'Public Sans', ui-sans-serif, system-ui, sans-serif",
      },
    },
    colorMode: {
      respectPrefersColorScheme: true,
    },
    navbar: {
      // No title text — docs.logos.co's own navbar shows only the
      // wordmark logo, swapped by color scheme, no text alongside it.
      logo: {
        alt: 'Logos',
        src: 'img/logo-light.png',
        srcDark: 'img/logo-dark.png',
        // No fixed width: the default navbar CSS constrains height only,
        // so width is left to scale automatically and keep the logo's
        // real aspect ratio instead of being stretched to a fixed box.
      },
      items: [
        {
          type: 'docSidebar',
          sidebarId: 'getStartedSidebar',
          label: 'Get started',
          position: 'left',
        },
        {
          to: '/get-started/choose-your-path',
          label: 'Your path',
          position: 'left',
        },
        {
          to: '/run-a-node',
          label: 'Run a node',
          position: 'left',
        },
        {
          to: '/build-an-app',
          label: 'Build an app',
          position: 'left',
        },
        {
          type: 'dropdown',
          label: 'Explore',
          position: 'left',
          items: [
            {type: 'docSidebar', sidebarId: 'basecampSidebar', label: 'Basecamp'},
            {type: 'docSidebar', sidebarId: 'blockchainSidebar', label: 'Blockchain'},
            {type: 'docSidebar', sidebarId: 'lezSidebar', label: 'LEZ'},
            {type: 'docSidebar', sidebarId: 'coreSidebar', label: 'Core'},
            {type: 'docSidebar', sidebarId: 'messagingSidebar', label: 'Messaging'},
            {type: 'docSidebar', sidebarId: 'storageSidebar', label: 'Storage'},
            {type: 'docSidebar', sidebarId: 'mixnetSidebar', label: 'Mixnet'},
            {
              type: 'docSidebar',
              sidebarId: 'peerDiscoverySidebar',
              label: 'Peer discovery',
            },
          ],
        },
        {
          href: 'https://github.com/logos-co/logos-docs',
          label: 'GitHub',
          position: 'right',
        },
      ],
    },
    footer: {
      style: 'dark',
      links: [
        {
          title: 'Docs',
          items: [
            {
              label: 'Get started',
              to: '/get-started/what-is-logos',
            },
          ],
        },
        {
          title: 'Community',
          items: [
            {
              label: 'GitHub',
              href: 'https://github.com/logos-co/logos-docs',
            },
          ],
        },
        {
          title: 'Legal',
          items: [
            {
              label: 'Terms and Conditions',
              href: 'https://logos.co/terms-and-conditions',
            },
          ],
        },
      ],
      copyright: `Copyright © ${new Date().getFullYear()} Logos. Built with Docusaurus.`,
    },
    prism: {
      // One brand-palette theme on Black (#152521) for both site themes; see
      // src/lib/prismThemes.ts.
      theme: logosCode,
      darkTheme: logosCode,
      // see https://github.com/facebook/docusaurus/issues/3559
      additionalLanguages: ['bash', 'cmake', 'nix', 'toml', 'ini', 'qml', 'powershell'],
    },
  } satisfies Preset.ThemeConfig,
};

export default config;
