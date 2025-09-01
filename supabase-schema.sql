-- Kohza Platform Database Schema
-- Run this in Supabase SQL Editor

-- Create custom types
CREATE TYPE user_role AS ENUM ('coach', 'student');
CREATE TYPE lesson_status AS ENUM ('draft', 'processing', 'published');

-- Profiles table (extends auth.users)
CREATE TABLE profiles (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT,
    role user_role NOT NULL DEFAULT 'student',
    avatar_url TEXT,
    bio TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Courses table
CREATE TABLE courses (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    price DECIMAL(10,2),
    thumbnail_url TEXT,
    coach_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    is_published BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Course modules
CREATE TABLE modules (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    course_id UUID REFERENCES courses(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    order_index INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Lessons with Mux integration
CREATE TABLE lessons (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    module_id UUID REFERENCES modules(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    duration INTEGER DEFAULT 0, -- in seconds
    mux_asset_id TEXT, -- Mux asset ID
    mux_playback_id TEXT, -- Mux playback ID
    video_url TEXT, -- Mux streaming URL
    status lesson_status DEFAULT 'draft',
    order_index INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Student enrollments
CREATE TABLE enrollments (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    student_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    course_id UUID REFERENCES courses(id) ON DELETE CASCADE NOT NULL,
    enrolled_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    progress DECIMAL(5,2) DEFAULT 0.00, -- percentage 0-100
    completed_at TIMESTAMP WITH TIME ZONE,
    UNIQUE(student_id, course_id)
);

-- Lesson progress tracking
CREATE TABLE lesson_progress (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    student_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    lesson_id UUID REFERENCES lessons(id) ON DELETE CASCADE NOT NULL,
    watch_time INTEGER DEFAULT 0, -- seconds watched
    completed BOOLEAN DEFAULT FALSE,
    last_watched_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(student_id, lesson_id)
);

-- Community discussions
CREATE TABLE discussions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    course_id UUID REFERENCES courses(id) ON DELETE CASCADE NOT NULL,
    author_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Discussion replies
CREATE TABLE discussion_replies (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    discussion_id UUID REFERENCES discussions(id) ON DELETE CASCADE NOT NULL,
    author_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Student notes
CREATE TABLE lesson_notes (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    student_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    lesson_id UUID REFERENCES lessons(id) ON DELETE CASCADE NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(student_id, lesson_id)
);

-- Create indexes for better performance
CREATE INDEX idx_courses_coach_id ON courses(coach_id);
CREATE INDEX idx_modules_course_id ON modules(course_id);
CREATE INDEX idx_lessons_module_id ON lessons(module_id);
CREATE INDEX idx_enrollments_student_id ON enrollments(student_id);
CREATE INDEX idx_enrollments_course_id ON enrollments(course_id);
CREATE INDEX idx_lesson_progress_student_id ON lesson_progress(student_id);
CREATE INDEX idx_discussions_course_id ON discussions(course_id);

-- Row Level Security (RLS) Policies

-- Enable RLS on all tables
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE modules ENABLE ROW LEVEL SECURITY;
ALTER TABLE lessons ENABLE ROW LEVEL SECURITY;
ALTER TABLE enrollments ENABLE ROW LEVEL SECURITY;
ALTER TABLE lesson_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE discussions ENABLE ROW LEVEL SECURITY;
ALTER TABLE discussion_replies ENABLE ROW LEVEL SECURITY;
ALTER TABLE lesson_notes ENABLE ROW LEVEL SECURITY;

-- Profiles policies
CREATE POLICY "Users can view their own profile" ON profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile" ON profiles
    FOR UPDATE USING (auth.uid() = id);

-- Courses policies
CREATE POLICY "Coaches can manage their own courses" ON courses
    FOR ALL USING (
        auth.uid() = coach_id OR 
        EXISTS (
            SELECT 1 FROM profiles 
            WHERE profiles.id = auth.uid() 
            AND profiles.role = 'coach'
        )
    );

CREATE POLICY "Students can view enrolled courses" ON courses
    FOR SELECT USING (
        is_published = TRUE AND (
            EXISTS (
                SELECT 1 FROM enrollments 
                WHERE enrollments.course_id = courses.id 
                AND enrollments.student_id = auth.uid()
            ) OR
            EXISTS (
                SELECT 1 FROM profiles 
                WHERE profiles.id = auth.uid() 
                AND profiles.role = 'coach'
            )
        )
    );

-- Modules policies
CREATE POLICY "Coaches can manage modules in their courses" ON modules
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM courses 
            WHERE courses.id = modules.course_id 
            AND courses.coach_id = auth.uid()
        )
    );

CREATE POLICY "Students can view modules in enrolled courses" ON modules
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM courses 
            JOIN enrollments ON enrollments.course_id = courses.id 
            WHERE courses.id = modules.course_id 
            AND enrollments.student_id = auth.uid()
        ) OR
        EXISTS (
            SELECT 1 FROM profiles 
            WHERE profiles.id = auth.uid() 
            AND profiles.role = 'coach'
        )
    );

-- Lessons policies
CREATE POLICY "Coaches can manage lessons in their courses" ON lessons
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM modules 
            JOIN courses ON courses.id = modules.course_id 
            WHERE modules.id = lessons.module_id 
            AND courses.coach_id = auth.uid()
        )
    );

CREATE POLICY "Students can view lessons in enrolled courses" ON lessons
    FOR SELECT USING (
        status = 'published' AND (
            EXISTS (
                SELECT 1 FROM modules 
                JOIN courses ON courses.id = modules.course_id 
                JOIN enrollments ON enrollments.course_id = courses.id 
                WHERE modules.id = lessons.module_id 
                AND enrollments.student_id = auth.uid()
            ) OR
            EXISTS (
                SELECT 1 FROM profiles 
                WHERE profiles.id = auth.uid() 
                AND profiles.role = 'coach'
            )
        )
    );

-- Enrollments policies
CREATE POLICY "Students can view their own enrollments" ON enrollments
    FOR SELECT USING (auth.uid() = student_id);

CREATE POLICY "Coaches can view enrollments in their courses" ON enrollments
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM courses 
            WHERE courses.id = enrollments.course_id 
            AND courses.coach_id = auth.uid()
        )
    );

-- Lesson progress policies
CREATE POLICY "Students can manage their own progress" ON lesson_progress
    FOR ALL USING (auth.uid() = student_id);

-- Discussion policies
CREATE POLICY "Users can view discussions in their courses" ON discussions
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM enrollments 
            WHERE enrollments.course_id = discussions.course_id 
            AND enrollments.student_id = auth.uid()
        ) OR
        EXISTS (
            SELECT 1 FROM courses 
            WHERE courses.id = discussions.course_id 
            AND courses.coach_id = auth.uid()
        )
    );

CREATE POLICY "Users can create discussions in their courses" ON discussions
    FOR INSERT WITH CHECK (
        auth.uid() = author_id AND (
            EXISTS (
                SELECT 1 FROM enrollments 
                WHERE enrollments.course_id = discussions.course_id 
                AND enrollments.student_id = auth.uid()
            ) OR
            EXISTS (
                SELECT 1 FROM courses 
                WHERE courses.id = discussions.course_id 
                AND courses.coach_id = auth.uid()
            )
        )
    );

-- Discussion replies policies
CREATE POLICY "Users can view replies in accessible discussions" ON discussion_replies
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM discussions 
            JOIN enrollments ON enrollments.course_id = discussions.course_id 
            WHERE discussions.id = discussion_replies.discussion_id 
            AND enrollments.student_id = auth.uid()
        ) OR
        EXISTS (
            SELECT 1 FROM discussions 
            JOIN courses ON courses.id = discussions.course_id 
            WHERE discussions.id = discussion_replies.discussion_id 
            AND courses.coach_id = auth.uid()
        )
    );

-- Notes policies
CREATE POLICY "Students can manage their own notes" ON lesson_notes
    FOR ALL USING (auth.uid() = student_id);

-- Functions for automatic profile creation
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, full_name, role)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'full_name', ''),
        COALESCE(NEW.raw_user_meta_data->>'role', 'student')::user_role
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to create profile on user signup
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add updated_at triggers
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_courses_updated_at BEFORE UPDATE ON courses
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_modules_updated_at BEFORE UPDATE ON modules
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_lessons_updated_at BEFORE UPDATE ON lessons
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Create storage buckets
INSERT INTO storage.buckets (id, name, public) VALUES 
    ('course-thumbnails', 'course-thumbnails', true),
    ('lesson-videos', 'lesson-videos', false);

-- Storage policies for course thumbnails
CREATE POLICY "Anyone can view course thumbnails" ON storage.objects
    FOR SELECT USING (bucket_id = 'course-thumbnails');

CREATE POLICY "Coaches can upload course thumbnails" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'course-thumbnails' AND
        auth.uid()::text = (storage.foldername(name))[1]
    );

CREATE POLICY "Coaches can update their course thumbnails" ON storage.objects
    FOR UPDATE USING (
        bucket_id = 'course-thumbnails' AND
        auth.uid()::text = (storage.foldername(name))[1]
    );

CREATE POLICY "Coaches can delete their course thumbnails" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'course-thumbnails' AND
        auth.uid()::text = (storage.foldername(name))[1]
    );

-- Insert some sample data (optional)
INSERT INTO profiles (id, email, full_name, role) VALUES
    ('550e8400-e29b-41d4-a716-446655440000', 'coach@example.com', 'Dr. Elena Rodriguez', 'coach'),
    ('550e8400-e29b-41d4-a716-446655440001', 'student@example.com', 'Sarah Chen', 'student');

-- Sample course
INSERT INTO courses (id, title, description, price, coach_id, is_published) VALUES
    ('650e8400-e29b-41d4-a716-446655440000', 'Mindful Leadership Mastery', 'Transform your leadership approach through mindfulness and conscious decision-making.', 297.00, '550e8400-e29b-41d4-a716-446655440000', true);

-- Sample enrollment
INSERT INTO enrollments (student_id, course_id) VALUES
    ('550e8400-e29b-41d4-a716-446655440001', '650e8400-e29b-41d4-a716-446655440000');