"""
Script to generate splash screen PNG for Android 12
Matches the MAPIX location pin logo
"""

from PIL import Image, ImageDraw
import math

def create_splash_icon(size=1152):
    """Create a circular splash icon with the MAPIX pin logo"""
    
    # Create transparent image
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    
    # Colors
    teal = (45, 107, 107, 255)  # #2D6B6B
    white = (255, 255, 255, 255)
    
    center = size // 2
    circle_radius = int(size * 0.42)  # Main circle takes 84% of image
    
    # Draw teal circle background
    draw.ellipse(
        [center - circle_radius, center - circle_radius,
         center + circle_radius, center + circle_radius],
        fill=teal
    )
    
    # Pin parameters - positioned to look like the original logo
    pin_radius = int(circle_radius * 0.52)  # The circular head of the pin
    pin_top = center - int(circle_radius * 0.55)  # Where the pin head starts
    pin_center_y = pin_top + pin_radius  # Center of the circular head
    
    # Bottom tip of the pin
    tip_y = center + int(circle_radius * 0.7)
    
    # Draw the pin (teardrop shape)
    # First, draw the circular head
    draw.ellipse(
        [center - pin_radius, pin_top,
         center + pin_radius, pin_top + pin_radius * 2],
        fill=white
    )
    
    # Draw the triangular bottom part (from circle edge to tip)
    # Calculate where the circle edge meets the triangle
    # Using points on the circle at about 45 degrees from bottom
    angle_offset = 50  # degrees from vertical
    edge_y = pin_center_y + int(pin_radius * math.cos(math.radians(angle_offset)))
    edge_x = int(pin_radius * math.sin(math.radians(angle_offset)))
    
    triangle_points = [
        (center - edge_x, edge_y),  # Left point on circle
        (center, tip_y),             # Bottom tip
        (center + edge_x, edge_y),   # Right point on circle
    ]
    draw.polygon(triangle_points, fill=white)
    
    # Fill the gap between circle and triangle with a rectangle
    draw.rectangle(
        [center - edge_x, pin_center_y, center + edge_x, edge_y],
        fill=white
    )
    
    # Draw inner teal circle (the hole in the pin)
    inner_radius = int(pin_radius * 0.42)
    draw.ellipse(
        [center - inner_radius, pin_center_y - inner_radius,
         center + inner_radius, pin_center_y + inner_radius],
        fill=teal
    )
    
    return img

# Generate and save
img = create_splash_icon(1152)
img.save('mapix_splash.png', 'PNG')
print("✓ Created mapix_splash.png")
print("\nNow run: dart run flutter_native_splash:create")
