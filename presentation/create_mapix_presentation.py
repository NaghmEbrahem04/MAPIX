"""
MAPIX PowerPoint Presentation Generator
Creates a professional academic presentation for the MAPIX Smart City Reporting App
"""

from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RgbColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE
from pptx.oxml.ns import nsmap
from pptx.oxml import parse_xml

# Color scheme - Modern teal/cyan theme matching MAPIX app
PRIMARY_COLOR = RgbColor(0x2D, 0x6B, 0x6B)      # Teal
SECONDARY_COLOR = RgbColor(0x00, 0xA8, 0x6B)    # Green accent
ACCENT_COLOR = RgbColor(0x9B, 0x6D, 0xFF)       # Purple (AI)
DARK_COLOR = RgbColor(0x1A, 0x1A, 0x2E)         # Dark background
LIGHT_COLOR = RgbColor(0xF5, 0xF7, 0xFA)        # Light background
WHITE = RgbColor(0xFF, 0xFF, 0xFF)
TEXT_DARK = RgbColor(0x2C, 0x3E, 0x50)
TEXT_LIGHT = RgbColor(0x7F, 0x8C, 0x8D)

def set_slide_background(slide, color):
    """Set solid background color for slide"""
    background = slide.background
    fill = background.fill
    fill.solid()
    fill.fore_color.rgb = color

def add_title_slide(prs):
    """Slide 1: Title/Cover slide"""
    slide_layout = prs.slide_layouts[6]  # Blank
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, DARK_COLOR)
    
    # Main title - MAPIX
    title_box = slide.shapes.add_textbox(Inches(0.5), Inches(1.5), Inches(9), Inches(1.5))
    tf = title_box.text_frame
    p = tf.paragraphs[0]
    p.text = "MAPIX"
    p.font.size = Pt(72)
    p.font.bold = True
    p.font.color.rgb = PRIMARY_COLOR
    p.alignment = PP_ALIGN.CENTER
    
    # Subtitle
    subtitle_box = slide.shapes.add_textbox(Inches(0.5), Inches(3), Inches(9), Inches(0.8))
    tf = subtitle_box.text_frame
    p = tf.paragraphs[0]
    p.text = "Smart City Reporting App"
    p.font.size = Pt(32)
    p.font.color.rgb = SECONDARY_COLOR
    p.alignment = PP_ALIGN.CENTER
    
    # Hebrew subtitle
    hebrew_box = slide.shapes.add_textbox(Inches(0.5), Inches(3.8), Inches(9), Inches(0.6))
    tf = hebrew_box.text_frame
    p = tf.paragraphs[0]
    p.text = "אפליקציית דיווח עירונית חכמה"
    p.font.size = Pt(24)
    p.font.color.rgb = WHITE
    p.alignment = PP_ALIGN.CENTER
    
    # Team members
    team_box = slide.shapes.add_textbox(Inches(0.5), Inches(5.2), Inches(9), Inches(1))
    tf = team_box.text_frame
    p = tf.paragraphs[0]
    p.text = "מפתחים: אהי אטרש נגם  |  חסן אסו עגאג"
    p.font.size = Pt(18)
    p.font.color.rgb = LIGHT_COLOR
    p.alignment = PP_ALIGN.CENTER
    
    # Mentor
    mentor_box = slide.shapes.add_textbox(Inches(0.5), Inches(5.8), Inches(9), Inches(0.5))
    tf = mentor_box.text_frame
    p = tf.paragraphs[0]
    p.text = "מנחה אקדמי: כרים אבו עפאש"
    p.font.size = Pt(16)
    p.font.color.rgb = TEXT_LIGHT
    p.alignment = PP_ALIGN.CENTER

def add_background_slide(prs):
    """Slide 2: Background and Problem"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, LIGHT_COLOR)
    
    # Title
    add_slide_title(slide, "רקע והבעיה", "Background & Problem")
    
    # Content boxes
    problems = [
        ("🏛️", "תקשורת לקויה", "קושי בתקשורת בין אזרחים לרשויות המקומיות"),
        ("🕳️", "דיווח מסורבל", "קושי בדיווח מפגעים עירוניים (בורות, תאורה, ניקיון)"),
        ("📋", "היעדר מערכת מרכזית", "אין מערכת אחודה לניהול וטיפול בדיווחים"),
        ("⏰", "זמני תגובה ארוכים", "עיכובים משמעותיים בטיפול במפגעים עירוניים"),
    ]
    
    y_start = 1.8
    for i, (icon, title, desc) in enumerate(problems):
        add_info_card(slide, 0.5 + (i % 2) * 4.7, y_start + (i // 2) * 2, 4.3, 1.7, icon, title, desc)

def add_problem_definition_slide(prs):
    """Slide 3: Problem Definition"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, LIGHT_COLOR)
    
    add_slide_title(slide, "הגדרת הבעיה", "Problem Definition")
    
    problems = [
        "📞  דיווח ידני מסורבל - טלפון או מייל",
        "❓  חוסר מעקב אחר סטטוס הדיווח",
        "📍  קושי באיתור מיקום מדויק של המפגע",
        "📷  היעדר תיעוד חזותי מסודר",
        "🔄  כפילויות בדיווחים על אותו מפגע",
    ]
    
    y = 2.0
    for problem in problems:
        box = slide.shapes.add_textbox(Inches(1), Inches(y), Inches(8), Inches(0.6))
        tf = box.text_frame
        p = tf.paragraphs[0]
        p.text = problem
        p.font.size = Pt(22)
        p.font.color.rgb = TEXT_DARK
        p.alignment = PP_ALIGN.RIGHT
        y += 0.85

def add_literature_slide(prs):
    """Slide 4: Literature Review"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, LIGHT_COLOR)
    
    add_slide_title(slide, "סקר ספרות ומצב קיים", "Literature Review")
    
    # Existing solutions
    box = slide.shapes.add_textbox(Inches(0.5), Inches(1.8), Inches(4.2), Inches(3))
    tf = box.text_frame
    tf.word_wrap = True
    
    p = tf.paragraphs[0]
    p.text = "פתרונות קיימים:"
    p.font.size = Pt(20)
    p.font.bold = True
    p.font.color.rgb = PRIMARY_COLOR
    
    solutions = ["• מוקד 106", "• FixMyStreet", "• SeeClickFix", "• אפליקציות עירוניות"]
    for sol in solutions:
        p = tf.add_paragraph()
        p.text = sol
        p.font.size = Pt(18)
        p.font.color.rgb = TEXT_DARK
    
    # Gaps
    box2 = slide.shapes.add_textbox(Inches(5), Inches(1.8), Inches(4.2), Inches(3))
    tf = box2.text_frame
    tf.word_wrap = True
    
    p = tf.paragraphs[0]
    p.text = "פערים שזיהינו:"
    p.font.size = Pt(20)
    p.font.bold = True
    p.font.color.rgb = ACCENT_COLOR
    
    gaps = ["• אין זיהוי אוטומטי של סוג המפגע", "• חוסר ניתוח חומרה", "• ממשק לא אינטואיטיבי", "• היעדר גיימיפיקציה"]
    for gap in gaps:
        p = tf.add_paragraph()
        p.text = gap
        p.font.size = Pt(18)
        p.font.color.rgb = TEXT_DARK

def add_project_goals_slide(prs):
    """Slide 5: Project Goals"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, DARK_COLOR)
    
    # Title
    title_box = slide.shapes.add_textbox(Inches(0.5), Inches(0.5), Inches(9), Inches(0.8))
    tf = title_box.text_frame
    p = tf.paragraphs[0]
    p.text = "מטרת הפרויקט"
    p.font.size = Pt(36)
    p.font.bold = True
    p.font.color.rgb = WHITE
    p.alignment = PP_ALIGN.CENTER
    
    goals = [
        ("🎯", "פיתוח אפליקציה חכמה", "אפליקציה מודרנית לדיווח מפגעים עירוניים"),
        ("🤖", "שילוב AI", "זיהוי אוטומטי של סוג המפגע מתמונות"),
        ("📊", "ניתוח חומרה", "קביעת רמת דחיפות אוטומטית"),
        ("⭐", "חווית משתמש", "ממשק פשוט ואינטואיטיבי לאזרחים"),
    ]
    
    y = 1.6
    for icon, title, desc in goals:
        add_dark_card(slide, 0.8, y, 8.4, 1, icon, title, desc)
        y += 1.2

def add_innovation_slide(prs):
    """Slide 6: Innovation in MAPIX"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, LIGHT_COLOR)
    
    add_slide_title(slide, "החידוש ב-MAPIX", "Innovation")
    
    innovations = [
        ("🧠", "AI Category Detection", "זיהוי אוטומטי של קטגוריית המפגע", ACCENT_COLOR),
        ("👁️", "CV Severity Analysis", "ניתוח חומרה מתמונות בזמן אמת", PRIMARY_COLOR),
        ("📈", "Smart Analytics", "ניתוח מגמות וזיהוי נקודות חמות", SECONDARY_COLOR),
        ("🏆", "Gamification", "מערכת נקודות ולידרבורד לעידוד", RgbColor(0xFF, 0xB3, 0x47)),
    ]
    
    x_positions = [0.3, 4.8]
    y_positions = [1.8, 3.5]
    
    for i, (icon, title, desc, color) in enumerate(innovations):
        x = x_positions[i % 2]
        y = y_positions[i // 2]
        add_feature_card(slide, x, y, 4.4, 1.5, icon, title, desc, color)

def add_architecture_slide(prs):
    """Slide 7: System Architecture"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, LIGHT_COLOR)
    
    add_slide_title(slide, "ארכיטקטורת המערכת", "System Architecture")
    
    # Architecture components
    components = [
        (3.5, 1.5, "Flutter App", "Android / iOS", PRIMARY_COLOR),
        (3.5, 3.0, "Supabase", "PostgreSQL + Auth + Storage", SECONDARY_COLOR),
        (1, 4.5, "Google ML Kit", "AI On-Device", ACCENT_COLOR),
        (6, 4.5, "Google Maps", "Location Services", RgbColor(0x42, 0x85, 0xF4)),
    ]
    
    for x, y, title, subtitle, color in components:
        shape = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(x), Inches(y), Inches(3), Inches(1))
        shape.fill.solid()
        shape.fill.fore_color.rgb = color
        shape.line.fill.background()
        
        tf = shape.text_frame
        tf.word_wrap = True
        p = tf.paragraphs[0]
        p.text = title
        p.font.size = Pt(18)
        p.font.bold = True
        p.font.color.rgb = WHITE
        p.alignment = PP_ALIGN.CENTER
        
        p2 = tf.add_paragraph()
        p2.text = subtitle
        p2.font.size = Pt(12)
        p2.font.color.rgb = LIGHT_COLOR
        p2.alignment = PP_ALIGN.CENTER
    
    # Arrows (using lines)
    slide.shapes.add_connector(1, Inches(5), Inches(2.5), Inches(5), Inches(3))
    slide.shapes.add_connector(1, Inches(3.5), Inches(4), Inches(2.5), Inches(4.5))
    slide.shapes.add_connector(1, Inches(6.5), Inches(4), Inches(7.5), Inches(4.5))

def add_technologies_slide(prs):
    """Slide 8: Technologies"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, DARK_COLOR)
    
    # Title
    title_box = slide.shapes.add_textbox(Inches(0.5), Inches(0.4), Inches(9), Inches(0.8))
    tf = title_box.text_frame
    p = tf.paragraphs[0]
    p.text = "טכנולוגיות"
    p.font.size = Pt(36)
    p.font.bold = True
    p.font.color.rgb = WHITE
    p.alignment = PP_ALIGN.CENTER
    
    techs = [
        ("Flutter / Dart", "שפת פיתוח ראשית", "פיתוח Cross-Platform"),
        ("Supabase", "בסיס נתונים", "PostgreSQL + Auth + Storage"),
        ("Google ML Kit", "בינה מלאכותית", "Image Labeling On-Device"),
        ("Google Maps", "מפות וניווט", "Location Services"),
        ("Computer Vision", "ניתוח תמונות", "Severity Analysis"),
    ]
    
    y = 1.4
    for name, category, desc in techs:
        # Tech name
        name_box = slide.shapes.add_textbox(Inches(0.5), Inches(y), Inches(3), Inches(0.5))
        tf = name_box.text_frame
        p = tf.paragraphs[0]
        p.text = name
        p.font.size = Pt(22)
        p.font.bold = True
        p.font.color.rgb = SECONDARY_COLOR
        
        # Category
        cat_box = slide.shapes.add_textbox(Inches(3.8), Inches(y), Inches(2.5), Inches(0.5))
        tf = cat_box.text_frame
        p = tf.paragraphs[0]
        p.text = category
        p.font.size = Pt(16)
        p.font.color.rgb = ACCENT_COLOR
        
        # Description
        desc_box = slide.shapes.add_textbox(Inches(6.5), Inches(y), Inches(3), Inches(0.5))
        tf = desc_box.text_frame
        p = tf.paragraphs[0]
        p.text = desc
        p.font.size = Pt(14)
        p.font.color.rgb = LIGHT_COLOR
        
        y += 0.9

def add_requirements_slide(prs):
    """Slide 9: Main Requirements"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, LIGHT_COLOR)
    
    add_slide_title(slide, "דרישות מרכזיות", "Main Requirements")
    
    # Smart Reporting section
    box1 = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(0.4), Inches(1.6), Inches(4.3), Inches(3.2))
    box1.fill.solid()
    box1.fill.fore_color.rgb = WHITE
    box1.line.color.rgb = PRIMARY_COLOR
    
    title1 = slide.shapes.add_textbox(Inches(0.6), Inches(1.8), Inches(4), Inches(0.5))
    tf = title1.text_frame
    p = tf.paragraphs[0]
    p.text = "📱 דיווח חכם"
    p.font.size = Pt(22)
    p.font.bold = True
    p.font.color.rgb = PRIMARY_COLOR
    
    reqs1 = ["• צילום ושליחת תמונה", "• מיקום GPS אוטומטי", "• זיהוי קטגוריה ב-AI", "• קביעת דחיפות אוטומטית"]
    y = 2.4
    for req in reqs1:
        req_box = slide.shapes.add_textbox(Inches(0.8), Inches(y), Inches(3.8), Inches(0.4))
        tf = req_box.text_frame
        p = tf.paragraphs[0]
        p.text = req
        p.font.size = Pt(16)
        p.font.color.rgb = TEXT_DARK
        y += 0.5
    
    # Management section
    box2 = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(5), Inches(1.6), Inches(4.3), Inches(3.2))
    box2.fill.solid()
    box2.fill.fore_color.rgb = WHITE
    box2.line.color.rgb = SECONDARY_COLOR
    
    title2 = slide.shapes.add_textbox(Inches(5.2), Inches(1.8), Inches(4), Inches(0.5))
    tf = title2.text_frame
    p = tf.paragraphs[0]
    p.text = "📋 ניהול דיווחים"
    p.font.size = Pt(22)
    p.font.bold = True
    p.font.color.rgb = SECONDARY_COLOR
    
    reqs2 = ["• מעקב סטטוס בזמן אמת", "• התראות במייל", "• ניווט למיקום המפגע", "• היסטוריית דיווחים"]
    y = 2.4
    for req in reqs2:
        req_box = slide.shapes.add_textbox(Inches(5.4), Inches(y), Inches(3.8), Inches(0.4))
        tf = req_box.text_frame
        p = tf.paragraphs[0]
        p.text = req
        p.font.size = Pt(16)
        p.font.color.rgb = TEXT_DARK
        y += 0.5

def add_categories_slide(prs):
    """Slide 10: Categories"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, LIGHT_COLOR)
    
    add_slide_title(slide, "קטגוריות המפגעים", "Report Categories")
    
    categories = [
        ("🚧", "תשתיות", "בורות, סדקים, ריצוף", RgbColor(0xFF, 0x6B, 0x6B)),
        ("💡", "תאורה", "פנסים שבורים, חשוך", RgbColor(0xFF, 0xB3, 0x47)),
        ("🧹", "ניקיון", "אשפה, לכלוך", RgbColor(0x00, 0xA8, 0x6B)),
        ("🌳", "צמחייה", "עצים, גינון", RgbColor(0x20, 0xB2, 0xAA)),
        ("🚗", "רכב נטוש", "רכבים נטושים", RgbColor(0x9B, 0x6D, 0xFF)),
        ("🎨", "גרפיטי", "השחתה, ונדליזם", RgbColor(0xFF, 0x6B, 0x8A)),
        ("⚠️", "בטיחות", "סכנות, מפגעים", RgbColor(0xE7, 0x4C, 0x3C)),
        ("📋", "אחר", "קטגוריות נוספות", RgbColor(0x8E, 0x8E, 0x93)),
    ]
    
    x_start = 0.3
    y_start = 1.6
    card_width = 2.2
    card_height = 1.4
    
    for i, (icon, name, desc, color) in enumerate(categories):
        x = x_start + (i % 4) * 2.4
        y = y_start + (i // 4) * 1.7
        
        shape = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(x), Inches(y), Inches(card_width), Inches(card_height))
        shape.fill.solid()
        shape.fill.fore_color.rgb = color
        shape.line.fill.background()
        
        # Icon
        icon_box = slide.shapes.add_textbox(Inches(x), Inches(y + 0.15), Inches(card_width), Inches(0.5))
        tf = icon_box.text_frame
        p = tf.paragraphs[0]
        p.text = icon
        p.font.size = Pt(28)
        p.alignment = PP_ALIGN.CENTER
        
        # Name
        name_box = slide.shapes.add_textbox(Inches(x), Inches(y + 0.65), Inches(card_width), Inches(0.35))
        tf = name_box.text_frame
        p = tf.paragraphs[0]
        p.text = name
        p.font.size = Pt(16)
        p.font.bold = True
        p.font.color.rgb = WHITE
        p.alignment = PP_ALIGN.CENTER
        
        # Description
        desc_box = slide.shapes.add_textbox(Inches(x), Inches(y + 1), Inches(card_width), Inches(0.3))
        tf = desc_box.text_frame
        p = tf.paragraphs[0]
        p.text = desc
        p.font.size = Pt(10)
        p.font.color.rgb = LIGHT_COLOR
        p.alignment = PP_ALIGN.CENTER

def add_ai_features_slide(prs):
    """Slide 11: AI Features"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, DARK_COLOR)
    
    # Title with AI gradient effect
    title_box = slide.shapes.add_textbox(Inches(0.5), Inches(0.4), Inches(9), Inches(0.8))
    tf = title_box.text_frame
    p = tf.paragraphs[0]
    p.text = "🤖 תכונות AI"
    p.font.size = Pt(36)
    p.font.bold = True
    p.font.color.rgb = ACCENT_COLOR
    p.alignment = PP_ALIGN.CENTER
    
    features = [
        ("🔍", "זיהוי אוטומטי", "מזהה את סוג המפגע מהתמונה באמצעות Google ML Kit"),
        ("📊", "Confidence Score", "מציג אחוז ביטחון לכל קטגוריה שזוהתה"),
        ("⚡", "קביעת דחיפות", "קובע אוטומטית את רמת הדחיפות לפי חומרת המפגע"),
        ("📴", "עובד Offline", "כל הניתוח מתבצע על המכשיר - ללא צורך באינטרנט"),
    ]
    
    y = 1.5
    for icon, title, desc in features:
        # Icon circle
        circle = slide.shapes.add_shape(MSO_SHAPE.OVAL, Inches(0.8), Inches(y), Inches(0.8), Inches(0.8))
        circle.fill.solid()
        circle.fill.fore_color.rgb = ACCENT_COLOR
        circle.line.fill.background()
        
        icon_box = slide.shapes.add_textbox(Inches(0.8), Inches(y + 0.15), Inches(0.8), Inches(0.5))
        tf = icon_box.text_frame
        p = tf.paragraphs[0]
        p.text = icon
        p.font.size = Pt(24)
        p.alignment = PP_ALIGN.CENTER
        
        # Title
        title_box = slide.shapes.add_textbox(Inches(2), Inches(y), Inches(3), Inches(0.5))
        tf = title_box.text_frame
        p = tf.paragraphs[0]
        p.text = title
        p.font.size = Pt(22)
        p.font.bold = True
        p.font.color.rgb = SECONDARY_COLOR
        
        # Description
        desc_box = slide.shapes.add_textbox(Inches(2), Inches(y + 0.45), Inches(7), Inches(0.5))
        tf = desc_box.text_frame
        p = tf.paragraphs[0]
        p.text = desc
        p.font.size = Pt(14)
        p.font.color.rgb = LIGHT_COLOR
        
        y += 1.15

def add_demo_slide(prs):
    """Slide 12: Demo / Screenshots"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, LIGHT_COLOR)
    
    add_slide_title(slide, "צילומי מסך / Demo", "Screenshots")
    
    screens = [
        ("🏠", "מסך הבית", "ניווט מרכזי"),
        ("📝", "יצירת דיווח", "3 שלבים פשוטים"),
        ("📋", "רשימת דיווחים", "סינון וחיפוש"),
        ("🗺️", "מפת דיווחים", "תצוגה גיאוגרפית"),
    ]
    
    x_start = 0.5
    for i, (icon, title, desc) in enumerate(screens):
        x = x_start + i * 2.3
        
        # Phone mockup placeholder
        shape = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(x), Inches(1.8), Inches(2), Inches(3.2))
        shape.fill.solid()
        shape.fill.fore_color.rgb = WHITE
        shape.line.color.rgb = PRIMARY_COLOR
        shape.line.width = Pt(2)
        
        # Icon
        icon_box = slide.shapes.add_textbox(Inches(x), Inches(2.5), Inches(2), Inches(0.8))
        tf = icon_box.text_frame
        p = tf.paragraphs[0]
        p.text = icon
        p.font.size = Pt(48)
        p.alignment = PP_ALIGN.CENTER
        
        # Placeholder text
        text_box = slide.shapes.add_textbox(Inches(x), Inches(3.5), Inches(2), Inches(0.5))
        tf = text_box.text_frame
        p = tf.paragraphs[0]
        p.text = "[Screenshot]"
        p.font.size = Pt(12)
        p.font.color.rgb = TEXT_LIGHT
        p.alignment = PP_ALIGN.CENTER
        
        # Title under mockup
        title_box = slide.shapes.add_textbox(Inches(x), Inches(5.1), Inches(2), Inches(0.4))
        tf = title_box.text_frame
        p = tf.paragraphs[0]
        p.text = title
        p.font.size = Pt(14)
        p.font.bold = True
        p.font.color.rgb = TEXT_DARK
        p.alignment = PP_ALIGN.CENTER

def add_risks_slide(prs):
    """Slide 13: Risk Management"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, LIGHT_COLOR)
    
    add_slide_title(slide, "ניהול סיכונים", "Risk Management")
    
    risks = [
        ("סיכון", "השפעה", "פתרון"),
        ("בעיות GPS/מיקום", "בינונית", "אפשרות בחירה ידנית על מפה"),
        ("איכות תמונות נמוכה", "גבוהה", "הנחיות למשתמש + דחיסת תמונות"),
        ("שגיאות AI בזיהוי", "בינונית", "אפשרות תיקון ידני של הקטגוריה"),
        ("עומס על השרת", "גבוהה", "Caching + Pagination"),
        ("אבטחת מידע", "גבוהה", "הצפנה + אימות דו-שלבי"),
    ]
    
    # Table header
    y = 1.8
    colors = [PRIMARY_COLOR, SECONDARY_COLOR, ACCENT_COLOR]
    x_positions = [0.5, 3.5, 5.5]
    widths = [2.8, 1.8, 3.5]
    
    for row_idx, row in enumerate(risks):
        for col_idx, (text, x, width) in enumerate(zip(row, x_positions, widths)):
            box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(width), Inches(0.5))
            tf = box.text_frame
            p = tf.paragraphs[0]
            p.text = text
            if row_idx == 0:
                p.font.bold = True
                p.font.size = Pt(16)
                p.font.color.rgb = colors[col_idx]
            else:
                p.font.size = Pt(14)
                p.font.color.rgb = TEXT_DARK
        y += 0.6

def add_timeline_slide(prs):
    """Slide 14: Project Timeline / Gantt"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, DARK_COLOR)
    
    # Title
    title_box = slide.shapes.add_textbox(Inches(0.5), Inches(0.4), Inches(9), Inches(0.8))
    tf = title_box.text_frame
    p = tf.paragraphs[0]
    p.text = "תוכנית עבודה"
    p.font.size = Pt(36)
    p.font.bold = True
    p.font.color.rgb = WHITE
    p.alignment = PP_ALIGN.CENTER
    
    phases = [
        ("שלב 1", "תכנון וניתוח", "הגדרת דרישות, עיצוב UI/UX", PRIMARY_COLOR, 1.0),
        ("שלב 2", "פיתוח UI", "בניית ממשק המשתמש ב-Flutter", SECONDARY_COLOR, 2.0),
        ("שלב 3", "Backend", "Supabase, אימות, מסד נתונים", ACCENT_COLOR, 2.5),
        ("שלב 4", "שילוב AI", "Google ML Kit, ניתוח תמונות", RgbColor(0xFF, 0xB3, 0x47), 1.5),
        ("שלב 5", "בדיקות", "Unit Tests, Integration Tests", RgbColor(0xFF, 0x6B, 0x6B), 1.0),
    ]
    
    y = 1.5
    total_width = 7.5
    
    for phase, title, desc, color, duration in phases:
        # Phase label
        label_box = slide.shapes.add_textbox(Inches(0.3), Inches(y), Inches(1.5), Inches(0.4))
        tf = label_box.text_frame
        p = tf.paragraphs[0]
        p.text = phase
        p.font.size = Pt(14)
        p.font.bold = True
        p.font.color.rgb = color
        
        # Title
        title_box = slide.shapes.add_textbox(Inches(0.3), Inches(y + 0.35), Inches(1.5), Inches(0.35))
        tf = title_box.text_frame
        p = tf.paragraphs[0]
        p.text = title
        p.font.size = Pt(12)
        p.font.color.rgb = LIGHT_COLOR
        
        # Bar
        bar_width = (duration / 8) * total_width
        bar = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(2), Inches(y + 0.1), Inches(bar_width), Inches(0.5))
        bar.fill.solid()
        bar.fill.fore_color.rgb = color
        bar.line.fill.background()
        
        # Description on bar
        desc_box = slide.shapes.add_textbox(Inches(2.1), Inches(y + 0.2), Inches(bar_width - 0.2), Inches(0.3))
        tf = desc_box.text_frame
        p = tf.paragraphs[0]
        p.text = desc
        p.font.size = Pt(10)
        p.font.color.rgb = WHITE
        
        y += 0.85

def add_summary_slide(prs):
    """Slide 15: Summary and Questions"""
    slide_layout = prs.slide_layouts[6]
    slide = prs.slides.add_slide(slide_layout)
    set_slide_background(slide, DARK_COLOR)
    
    # Title
    title_box = slide.shapes.add_textbox(Inches(0.5), Inches(0.8), Inches(9), Inches(1))
    tf = title_box.text_frame
    p = tf.paragraphs[0]
    p.text = "סיכום"
    p.font.size = Pt(48)
    p.font.bold = True
    p.font.color.rgb = PRIMARY_COLOR
    p.alignment = PP_ALIGN.CENTER
    
    # Achievements
    achievements = [
        "✅ אפליקציה מלאה לדיווח מפגעים עירוניים",
        "✅ שילוב AI לזיהוי אוטומטי של קטגוריות",
        "✅ ניתוח חומרה אוטומטי מתמונות",
        "✅ מערכת גיימיפיקציה לעידוד משתמשים",
        "✅ ממשק משתמש מודרני ואינטואיטיבי",
    ]
    
    y = 2.0
    for achievement in achievements:
        box = slide.shapes.add_textbox(Inches(1.5), Inches(y), Inches(7), Inches(0.5))
        tf = box.text_frame
        p = tf.paragraphs[0]
        p.text = achievement
        p.font.size = Pt(20)
        p.font.color.rgb = WHITE
        p.alignment = PP_ALIGN.CENTER
        y += 0.55
    
    # Questions
    q_box = slide.shapes.add_textbox(Inches(0.5), Inches(4.8), Inches(9), Inches(0.8))
    tf = q_box.text_frame
    p = tf.paragraphs[0]
    p.text = "?שאלות"
    p.font.size = Pt(36)
    p.font.bold = True
    p.font.color.rgb = SECONDARY_COLOR
    p.alignment = PP_ALIGN.CENTER
    
    # Thank you
    thanks_box = slide.shapes.add_textbox(Inches(0.5), Inches(5.3), Inches(9), Inches(0.5))
    tf = thanks_box.text_frame
    p = tf.paragraphs[0]
    p.text = "!תודה רבה"
    p.font.size = Pt(24)
    p.font.color.rgb = LIGHT_COLOR
    p.alignment = PP_ALIGN.CENTER

# Helper functions
def add_slide_title(slide, hebrew_title, english_subtitle=""):
    """Add a standard slide title"""
    title_box = slide.shapes.add_textbox(Inches(0.5), Inches(0.3), Inches(9), Inches(0.7))
    tf = title_box.text_frame
    p = tf.paragraphs[0]
    p.text = hebrew_title
    p.font.size = Pt(32)
    p.font.bold = True
    p.font.color.rgb = PRIMARY_COLOR
    p.alignment = PP_ALIGN.CENTER
    
    if english_subtitle:
        sub_box = slide.shapes.add_textbox(Inches(0.5), Inches(0.9), Inches(9), Inches(0.4))
        tf = sub_box.text_frame
        p = tf.paragraphs[0]
        p.text = english_subtitle
        p.font.size = Pt(16)
        p.font.color.rgb = TEXT_LIGHT
        p.alignment = PP_ALIGN.CENTER

def add_info_card(slide, x, y, width, height, icon, title, desc):
    """Add an info card with icon, title, and description"""
    shape = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(x), Inches(y), Inches(width), Inches(height))
    shape.fill.solid()
    shape.fill.fore_color.rgb = WHITE
    shape.line.color.rgb = PRIMARY_COLOR
    shape.line.width = Pt(1)
    
    # Icon
    icon_box = slide.shapes.add_textbox(Inches(x + 0.15), Inches(y + 0.15), Inches(0.6), Inches(0.5))
    tf = icon_box.text_frame
    p = tf.paragraphs[0]
    p.text = icon
    p.font.size = Pt(24)
    
    # Title
    title_box = slide.shapes.add_textbox(Inches(x + 0.7), Inches(y + 0.2), Inches(width - 0.9), Inches(0.4))
    tf = title_box.text_frame
    p = tf.paragraphs[0]
    p.text = title
    p.font.size = Pt(16)
    p.font.bold = True
    p.font.color.rgb = TEXT_DARK
    
    # Description
    desc_box = slide.shapes.add_textbox(Inches(x + 0.15), Inches(y + 0.7), Inches(width - 0.3), Inches(height - 0.9))
    tf = desc_box.text_frame
    tf.word_wrap = True
    p = tf.paragraphs[0]
    p.text = desc
    p.font.size = Pt(12)
    p.font.color.rgb = TEXT_LIGHT

def add_dark_card(slide, x, y, width, height, icon, title, desc):
    """Add a card for dark backgrounds"""
    shape = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(x), Inches(y), Inches(width), Inches(height))
    shape.fill.solid()
    shape.fill.fore_color.rgb = RgbColor(0x2A, 0x2A, 0x4A)
    shape.line.color.rgb = PRIMARY_COLOR
    shape.line.width = Pt(1)
    
    # Icon
    icon_box = slide.shapes.add_textbox(Inches(x + 0.2), Inches(y + 0.25), Inches(0.6), Inches(0.5))
    tf = icon_box.text_frame
    p = tf.paragraphs[0]
    p.text = icon
    p.font.size = Pt(24)
    
    # Title
    title_box = slide.shapes.add_textbox(Inches(x + 0.9), Inches(y + 0.15), Inches(2.5), Inches(0.4))
    tf = title_box.text_frame
    p = tf.paragraphs[0]
    p.text = title
    p.font.size = Pt(18)
    p.font.bold = True
    p.font.color.rgb = SECONDARY_COLOR
    
    # Description
    desc_box = slide.shapes.add_textbox(Inches(x + 0.9), Inches(y + 0.55), Inches(width - 1.2), Inches(0.4))
    tf = desc_box.text_frame
    p = tf.paragraphs[0]
    p.text = desc
    p.font.size = Pt(12)
    p.font.color.rgb = LIGHT_COLOR

def add_feature_card(slide, x, y, width, height, icon, title, desc, color):
    """Add a feature card with custom color"""
    shape = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(x), Inches(y), Inches(width), Inches(height))
    shape.fill.solid()
    shape.fill.fore_color.rgb = WHITE
    shape.line.color.rgb = color
    shape.line.width = Pt(2)
    
    # Color bar on left
    bar = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(x), Inches(y), Inches(0.08), Inches(height))
    bar.fill.solid()
    bar.fill.fore_color.rgb = color
    bar.line.fill.background()
    
    # Icon
    icon_box = slide.shapes.add_textbox(Inches(x + 0.2), Inches(y + 0.2), Inches(0.6), Inches(0.5))
    tf = icon_box.text_frame
    p = tf.paragraphs[0]
    p.text = icon
    p.font.size = Pt(28)
    
    # Title
    title_box = slide.shapes.add_textbox(Inches(x + 0.8), Inches(y + 0.2), Inches(width - 1), Inches(0.4))
    tf = title_box.text_frame
    p = tf.paragraphs[0]
    p.text = title
    p.font.size = Pt(16)
    p.font.bold = True
    p.font.color.rgb = color
    
    # Description
    desc_box = slide.shapes.add_textbox(Inches(x + 0.2), Inches(y + 0.8), Inches(width - 0.4), Inches(0.6))
    tf = desc_box.text_frame
    tf.word_wrap = True
    p = tf.paragraphs[0]
    p.text = desc
    p.font.size = Pt(11)
    p.font.color.rgb = TEXT_DARK

def create_presentation():
    """Create the complete MAPIX presentation"""
    prs = Presentation()
    prs.slide_width = Inches(10)
    prs.slide_height = Inches(5.625)  # 16:9 aspect ratio
    
    # Add all slides
    add_title_slide(prs)           # Slide 1
    add_background_slide(prs)      # Slide 2
    add_problem_definition_slide(prs)  # Slide 3
    add_literature_slide(prs)      # Slide 4
    add_project_goals_slide(prs)   # Slide 5
    add_innovation_slide(prs)      # Slide 6
    add_architecture_slide(prs)    # Slide 7
    add_technologies_slide(prs)    # Slide 8
    add_requirements_slide(prs)    # Slide 9
    add_categories_slide(prs)      # Slide 10
    add_ai_features_slide(prs)     # Slide 11
    add_demo_slide(prs)            # Slide 12
    add_risks_slide(prs)           # Slide 13
    add_timeline_slide(prs)        # Slide 14
    add_summary_slide(prs)         # Slide 15
    
    # Save the presentation
    output_path = "MAPIX_Presentation.pptx"
    prs.save(output_path)
    print(f"✅ Presentation saved to: {output_path}")
    print(f"📊 Total slides: {len(prs.slides)}")
    return output_path

if __name__ == "__main__":
    create_presentation()

