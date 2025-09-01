# Technology Stack

## Build System & Framework
- **Build Tool**: Vite (ES modules, fast HMR)
- **Module System**: ESNext with bundler resolution
- **TypeScript**: ES2022 target with React JSX support
- **Package Manager**: npm

## Frontend Technologies
- **Languages**: TypeScript, JavaScript, HTML5, CSS3
- **Styling**: Tailwind CSS (via CDN)
- **Fonts**: Inter (sans-serif), Playfair Display (serif) from Google Fonts
- **Icons**: Heroicons (inline SVG)

## External Services & APIs
- **AI Integration**: Gemini API (Google's AI service)
- **Authentication**: Supabase (referenced in login.html)

## Development Configuration
- **Path Aliases**: `@/*` maps to project root
- **JSX**: React JSX transform enabled
- **Module Detection**: Forced for better compatibility
- **Experimental**: Decorators enabled

## Common Commands
```bash
# Install dependencies
npm install

# Start development server
npm run dev

# Build for production
npm run build

# Preview production build
npm run preview
```

## Environment Setup
- Create `.env.local` file with required API keys
- Set `GEMINI_API_KEY` for AI functionality
- Environment variables are exposed via Vite's define config

## Browser Support
- Modern browsers supporting ES2022
- DOM and DOM.Iterable APIs required