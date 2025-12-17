"""
Test Fruit Recognition Model
Tests the trained model with actual fruit images to verify it works correctly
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
DATASET_DIR = BASE_DIR / "datasets" / "fruit_recognition" / "Fruits and Vegetables Image Recognition Dataset"
TEST_DIR = DATASET_DIR / "test"
TRAIN_DIR = DATASET_DIR / "train"

IMG_SIZE = 224

print("=" * 60)
print("TESTING FRUIT RECOGNITION MODEL")
print("=" * 60)

# Load class names
class_file = MODELS_DIR / "fruit_recognition_classes.json"
if not class_file.exists():
    print(f"ERROR: Class file not found: {class_file}")
    sys.exit(1)

with open(class_file, 'r') as f:
    class_mapping = json.load(f)
    class_names = [class_mapping[str(i)] for i in range(len(class_mapping))]

print(f"\nLoaded {len(class_names)} classes")
print(f"Classes: {', '.join(class_names[:10])}...")

# Load model
model_file = MODELS_DIR / "fruit_recognition_final.keras"
if not model_file.exists():
    model_file = MODELS_DIR / "fruit_recognition_best.keras"

if not model_file.exists():
    print(f"\nERROR: Model file not found!")
    print(f"Looking for: {MODELS_DIR / 'fruit_recognition_final.keras'}")
    print(f"Or: {MODELS_DIR / 'fruit_recognition_best.keras'}")
    sys.exit(1)

print(f"\nLoading model: {model_file.name}")
model = keras.models.load_model(model_file)
print("Model loaded successfully!")

def test_image(image_path, expected_class=None):
    """Test a single image"""
    if not os.path.exists(image_path):
        print(f"  ERROR: Image not found: {image_path}")
        return None
    
    # Load and preprocess
    img = Image.open(image_path).convert('RGB').resize((IMG_SIZE, IMG_SIZE))
    img_array = np.array(img) / 255.0
    img_array = np.expand_dims(img_array, axis=0)
    
    # Predict
    predictions = model.predict(img_array, verbose=0)
    top3_indices = np.argsort(predictions[0])[-3:][::-1]
    
    results = []
    for idx in top3_indices:
        results.append({
            'class': class_names[idx],
            'confidence': float(predictions[0][idx])
        })
    
    return results

# Test with random images from test set
print("\n" + "=" * 60)
print("TESTING WITH RANDOM FRUIT IMAGES")
print("=" * 60)

test_results = []
if TEST_DIR.exists():
    # Get one image from each class - TEST ALL CLASSES
    for class_name in class_names:  # Test ALL classes
        class_dir = TEST_DIR / class_name
        if class_dir.exists():
            images = list(class_dir.glob("*.jpg")) + list(class_dir.glob("*.png")) + list(class_dir.glob("*.JPG"))
            if images:
                test_img = images[0]
                print(f"\nTesting: {class_name}")
                print(f"  Image: {test_img.name}")
                results = test_image(str(test_img), class_name)
                if results:
                    top1 = results[0]
                    is_correct = top1['class'].lower() == class_name.lower()
                    test_results.append({
                        'expected': class_name,
                        'predicted': top1['class'],
                        'confidence': top1['confidence'],
                        'correct': is_correct
                    })
                    print(f"  Expected: {class_name}")
                    print(f"  Predicted: {top1['class']} ({top1['confidence']*100:.1f}%)")
                    print(f"  Status: {'✓ CORRECT' if is_correct else '✗ WRONG'}")
                    if len(results) > 1:
                        print(f"  Top 3:")
                        for i, r in enumerate(results[:3], 1):
                            print(f"    {i}. {r['class']}: {r['confidence']*100:.1f}%")

# Summary
print("\n" + "=" * 60)
print("TEST SUMMARY")
print("=" * 60)
if test_results:
    correct = sum(1 for r in test_results if r['correct'])
    total = len(test_results)
    accuracy = (correct / total) * 100
    avg_confidence = sum(r['confidence'] for r in test_results) / total
    
    print(f"\nTests performed: {total}")
    print(f"Correct predictions: {correct}/{total}")
    print(f"Test accuracy: {accuracy:.1f}%")
    print(f"Average confidence: {avg_confidence*100:.1f}%")
    
    print("\n" + "=" * 60)
    if accuracy >= 80:
        print("✓ MODEL IS WORKING WELL!")
        print("  Accuracy above 80% - Ready for Flutter app!")
    elif accuracy >= 60:
        print("⚠ MODEL IS OKAY")
        print("  Accuracy 60-80% - May need more training")
    else:
        print("✗ MODEL NEEDS MORE TRAINING")
        print("  Accuracy below 60% - Keep training")
    print("=" * 60)
else:
    print("No test results available")

print("\nTest complete!")

