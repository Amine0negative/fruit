"""
Test Fruit Model with Your Own Image
Upload or provide path to your own fruit image to test the model
"""
import sys
import os
from pathlib import Path
import numpy as np
import tensorflow as tf
from tensorflow import keras
from PIL import Image
import json

# Fix encoding
if sys.platform == 'win32':
    import io
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

BASE_DIR = Path(__file__).parent.parent
MODELS_DIR = BASE_DIR / "models"
IMG_SIZE = 224

print("=" * 60)
print("TEST MODEL WITH YOUR OWN FRUIT IMAGE")
print("=" * 60)

# Load class names
class_file = MODELS_DIR / "fruit_recognition_classes.json"
if not class_file.exists():
    print(f"ERROR: Class file not found: {class_file}")
    sys.exit(1)

with open(class_file, 'r') as f:
    class_mapping = json.load(f)
    class_names = [class_mapping[str(i)] for i in range(len(class_mapping))]

print(f"\nModel can recognize {len(class_names)} fruits/vegetables:")
print(f"{', '.join(class_names)}")

# Load model
model_file = MODELS_DIR / "fruit_recognition_final.keras"
if not model_file.exists():
    model_file = MODELS_DIR / "fruit_recognition_best.keras"

if not model_file.exists():
    print(f"\nERROR: Model file not found!")
    sys.exit(1)

print(f"\nLoading model: {model_file.name}")
model = keras.models.load_model(model_file)
print("Model loaded!")

def predict_fruit(image_path):
    """Predict fruit from image"""
    if not os.path.exists(image_path):
        print(f"ERROR: Image not found: {image_path}")
        return None
    
    # Load and preprocess
    try:
        img = Image.open(image_path).convert('RGB').resize((IMG_SIZE, IMG_SIZE))
        img_array = np.array(img) / 255.0
        img_array = np.expand_dims(img_array, axis=0)
        
        # Predict
        predictions = model.predict(img_array, verbose=0)
        top5_indices = np.argsort(predictions[0])[-5:][::-1]
        
        results = []
        for idx in top5_indices:
            results.append({
                'class': class_names[idx],
                'confidence': float(predictions[0][idx])
            })
        
        return results
    except Exception as e:
        print(f"ERROR processing image: {e}")
        return None

# Get image path from user
print("\n" + "=" * 60)
print("HOW TO USE:")
print("=" * 60)
print("1. Place your fruit image in a folder")
print("2. Provide the full path to the image")
print("3. Or drag and drop the image file")
print("=" * 60)

# Try to get image from command line argument
if len(sys.argv) > 1:
    image_path = sys.argv[1]
else:
    print("\nEnter the path to your fruit image:")
    print("(Or press Enter to test with a sample from dataset)")
    image_path = input("Image path: ").strip().strip('"').strip("'")

# If no path provided, use a sample from test dataset
if not image_path:
    test_dir = BASE_DIR / "datasets" / "fruit_recognition" / "Fruits and Vegetables Image Recognition Dataset" / "test"
    if test_dir.exists():
        # Find first available image
        for class_dir in test_dir.iterdir():
            if class_dir.is_dir():
                images = list(class_dir.glob("*.jpg")) + list(class_dir.glob("*.png"))
                if images:
                    image_path = str(images[0])
                    print(f"\nUsing sample image: {images[0].name} ({class_dir.name})")
                    break

if not image_path or not os.path.exists(image_path):
    print(f"\nERROR: Image not found: {image_path}")
    print("\nPlease provide a valid image path.")
    sys.exit(1)

print(f"\nTesting image: {image_path}")
print("=" * 60)

results = predict_fruit(image_path)
if results:
    print("\nPREDICTION RESULTS:")
    print("-" * 60)
    for i, r in enumerate(results, 1):
        bar = "█" * int(r['confidence'] * 50)
        print(f"{i}. {r['class']:20s} {r['confidence']*100:5.1f}% [{bar}]")
    
    top1 = results[0]
    print("\n" + "=" * 60)
    print(f"TOP PREDICTION: {top1['class']}")
    print(f"Confidence: {top1['confidence']*100:.1f}%")
    
    if top1['confidence'] > 0.7:
        print("Status: ✓ HIGH CONFIDENCE - Model is confident!")
    elif top1['confidence'] > 0.5:
        print("Status: ⚠ MEDIUM CONFIDENCE - Model is somewhat sure")
    else:
        print("Status: ✗ LOW CONFIDENCE - Model is uncertain")
    print("=" * 60)
else:
    print("Failed to predict")

print("\nTest complete!")

