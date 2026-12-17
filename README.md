<p align="center">
  <a href="https://ajrass.vercel.app" target="_blank" rel="noopener noreferrer">
    <img src="public/brand/ajrass-logo-3d.svg" alt="Ajrass Tajemouti 3D Brand Logo" width="144" height="144" />
  </a>
</p>

<a name="readme-top"></a>

# 📖 Recipe Atelier (Recipe App) <a name="about-project"></a>

**Recipe Atelier** is a full-stack **Ruby on Rails 7.2 + PostgreSQL + Tailwind CSS v4 + Hotwire** culinary platform designed with a warm **Terracotta & Herb Cookbook Editorial** aesthetic. Organize signature recipes, dynamically scale serving sizes, cook distraction-free with Cook Mode, track your pantry inventory, auto-generate exact shopping lists with CSV/TXT exports, and consult an **AI Sous-Chef** powered by Gemini with a deterministic Ruby culinary engine fallback.

---

# 📗 Table of Contents

- [📖 About the Project](#about-project)
  - [🛠 Built With](#built-with)
  - [✨ Key Features](#key-features)
- [🚀 Live Demo](#live-demo)
- [💻 Getting Started](#getting-started)
  - [Prerequisites](#prerequisites)
  - [Setup & Install](#setup)
  - [Run Tests & Linters](#run-tests)
- [👥 Authors & Contributors](#authors)
- [🤝 Contributing](#contributing)
- [⭐️ Show your support](#support)
- [🙏 Acknowledgements](#acknowledgements)
- [📝 License](#license)

---

## 🛠 Built With <a name="built-with"></a>

- **Ruby 3.4.9 & Ruby on Rails 7.2**
- **PostgreSQL** (with composite indexes and zero-N+1 SQL aggregations)
- **Tailwind CSS v4** (`tailwindcss-rails`) with Light ("Artisanal Linen & Terracotta") & Dark ("Cast-Iron Bistro") modes
- **Hotwire** (Turbo 8 Streams/Frames + Stimulus controllers)
- **Devise & CanCanCan** (strict ownership authorization + 1-click Live Demo login)
- **Server-Side AI Sous-Chef** (`Net::HTTP` Gemini API + bilingual EN/FR deterministic culinary fallback)
- **Native Rails I18n** (`EN` / `FR`) & **PWA** (`manifest.webmanifest` + safe `sw.js`)
- **RSpec & RuboCop** with GitHub Actions CI

### ✨ Key Features <a name="key-features"></a>

- **Public Recipe Discovery (`/public_recipes`):** Editorial hero, live community stats, instant search & filtering by cuisine, difficulty, and max total time.
- **Interactive Recipe Detail (`/recipes/:id`):** Live Turbo Stream Public/Private toggle, real-time Serving-Size Scaler, distraction-free Cook Mode checklist, and inline Ingredient Manager.
- **Smart Pantry Inventory (`/foods`):** Searchable pantry stock tracker with inline quantity updates and quick add/delete.
- **Automated General Shopping List (`/general_shopping_list`):** Zero-N+1 SQL calculation comparing all recipe requirements against pantry stock, complete with interactive check-off progress, print-friendly layout, and **CSV / TXT export**.
- **AI Sous-Chef (`POST /ai_sous_chef`):** Context-aware dish ideas, smart ingredient swaps, chef technique tips, and pantry boosters inside a Turbo Frame.
- **1-Click Live Demo (`POST /demo_session`):** Instant access to a pre-seeded chef account (`chef@recipeatelier.app`) with 20 pantry ingredients and 7 curated recipes.

[![Architecture diagram of tajemouti/rails_group_project](https://gitdiagram.com/tajemouti/rails_group_project/diagram.png)](https://gitdiagram.com/tajemouti/rails_group_project?utm_source=readme&utm_medium=picture)

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## 🚀 Live Demo <a name="live-demo"></a>

- [Live Demo Link](https://recipe-atelier.onrender.com/)

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## 💻 Getting Started <a name="getting-started"></a>

### Prerequisites

- Ruby `3.4.9` (see `.ruby-version`)
- PostgreSQL 14+ (supports custom `PGPORT`, defaults to `5432`)
- Bundler

### Setup & Install <a name="setup"></a>

```bash
git clone https://github.com/tajemouti/rails_group_project.git
cd rails_group_project
cp .env.example .env
bundle install
bin/rails db:prepare
bin/rails db:seed
bin/dev
```

### Run Tests & Linters <a name="run-tests"></a>

```bash
bundle exec rspec
bundle exec rubocop
bin/rails tailwindcss:build
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## 👥 Authors & Contributors <a name="authors"></a>

Originally built as a collaborative Ruby on Rails team project and modernized into **Recipe Atelier**:

- **Ajrass Tajemouti** — Modernization Lead & Original Co-Author
  - Portfolio: [ajrass.vercel.app](https://ajrass.vercel.app)
  - GitHub: [@tajemouti](https://github.com/tajemouti)
- **Mohammad Newton** — Original Co-Author
  - GitHub: [@newton](https://github.com/mohammadnewton)
- **Ngala Mac** — Original Co-Author
  - GitHub: [@ngala](https://github.com/ngalamac)

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## 🤝 Contributing <a name="contributing"></a>

Contributions, issues, and feature requests are welcome! Feel free to check the [issues page](../../issues/).

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## ⭐️ Show your support <a name="support"></a>

If you like this project, please give it a star on GitHub!

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## 🙏 Acknowledgements <a name="acknowledgements"></a>

Thanks to Microverse and all original team contributors who laid the foundation of this Ruby on Rails application.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## 📝 License <a name="license"></a>

This project is [MIT](/LICENSE) licensed.

<p align="right">(<a href="#readme-top">back to top</a>)</p>
