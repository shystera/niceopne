# Project Structure

## File Organization
This is a flat-structured web application with HTML pages, corresponding CSS files, and shared JavaScript functionality.

## File Naming Conventions
- **HTML Pages**: Descriptive names matching functionality (e.g., `login.html`, `course-detail.html`)
- **CSS Files**: Match corresponding HTML file names (e.g., `login.css`, `course-detail.css`)
- **TypeScript/JavaScript**: 
  - `index.js` - Main shared functionality
  - `index.tsx` - React components (when used)
  - `*.tsx` - TypeScript React components

## Page Categories

### Core Application Pages
- `index.html` - Landing page with hero, features, testimonials
- `role.html` - User role selection
- `login.html` / `signup.html` - Authentication flows

### Dashboard Pages
- `student-panel.html` - Student dashboard
- `coach-admin-panel.html` - Coach/admin dashboard

### Course Management
- `course-detail.html` - Individual course view
- `create-course.html` - Course creation interface
- `edit-course.html` - Course editing interface
- `build-course.html` - Course building tools
- `lesson-player.html` - Video lesson player

### Community Features
- `community.html` - Community hub
- `thread-detail.html` - Discussion thread view

### Media
- `video.html` - Video player/management

## Configuration Files
- `vite.config.ts` - Vite build configuration
- `tsconfig.json` - TypeScript compiler options
- `package.json` - Dependencies and scripts
- `.env.local` - Environment variables (API keys)
- `metadata.json` / `metadata-1.json` - App metadata

## Styling Architecture
- Each HTML page has a corresponding CSS file
- Tailwind CSS used via CDN for utility classes
- Custom CSS for component-specific styling
- Consistent color scheme: Purple theme with dark background
- Typography: Inter (body), Playfair Display (headings)

## Asset Management
- External fonts loaded from Google Fonts
- Icons use inline SVG (Heroicons style)
- Images referenced via external URLs or placeholder services
- No local asset directory structure