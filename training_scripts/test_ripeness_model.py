"""
Test Ripeness Detection Model
Tests the trained ripeness detection model with images from the test dataset.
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
sys.stdout.reconfigure(encoding='utf-8')

BASE_DIR = Path(__file__).parent.parent
MODELS_DIR = BASE_DIR / "models"
TEST_DIR = BASE_DIR / "datasets" / "ripeness_detection" / "Fresh and Stale Images of Fruits and Vegetables" / "test"

IMG_SIZE = 224

# Load class mapping
class_mapping_path = MODELS_DIR / "ripeness_detection_classes.json"
if not class_mapping_path.exists():
    print(f"ERROR: Class mapping not found: {class_mapping_path}")
    sys.exit(1)

with open(class_mapping_path, 'r') as f:
    class_mapping = json.load(f)

# Reverse mapping (index -> name)
class_names = [class_mapping[str(i)] for i in range(len(class_mapping))]

# Load model
model_path = MODELS_DIR / "ripeness_detection_final.keras"
if not model_path.exists():
    print(f"ERROR: Model not found: {model_path}")
    print("Please train the model first using train_ripeness_detection.py")
    sys.exit(1)

print("Loading model...")
model = keras.models.load_model(model_path)
print(f"Model loaded: {model_path}")

def test_image(image_path, expected_class=None):
    """Test a single image"""
    if not os.path.exists(image_path):
        print(f"Image not found: {image_path}")
        return None
    
    # Load and preprocess
    img = Image.open(image_path).convert('RGB').resize((IMG_SIZE, IMG_SIZE))
    img_array = np.array(img) / 255.0
    img_array = np.expand_dims(img_array, axis=0)
    
    # Predict
    predictions = model.predict(img_array, verbose=0)
    predicted_idx = np.argmax(predictions[0])
    predicted_class = class_names[predicted_idx]
    confidence = float(predictions[0][predicted_idx])
    
    # Get top predictions
    top_indices = np.argsort(predictions[0])[::-1][:2]
    top_predictions = [
        {
            'class': class_names[idx],
            'confidence': float(predictions[0][idx])
        }
        for idx in top_indices
    ]
    
    return {
        'class': predicted_class,
        'confidence': confidence,
        'top_predictions': top_predictions
    }

# Test all classes
print("\n" + "=" * 60)
print("TESTING RIPENESS DETECTION MODEL")
print("=" * 60)
print(f"Test directory: {TEST_DIR}")
print("=" * 60)

test_results = []
if TEST_DIR.exists():
    # Test both fresh and stale classes
    for class_name in class_names:
        class_dir = TEST_DIR / class_name
        if class_dir.exists():
            images = list(class_dir.glob("*.jpg")) + list(class_dir.glob("*.png")) + list(class_dir.glob("*.JPG"))
            if images:
                test_img = images[0]
                print(f"\nTesting: {class_name}")
                print(f"  Image: {test_img.name}")
                results = test_image(str(test_img), class_name)
                if results:
                    top1 = results['top_predictions'][0]
                    is_correct = top1['class'].lower() == class_name.lower()
                    status = "CORRECT" if is_correct else "WRONG"
                    print(f"  Expected: {class_name}")
                    print(f"  Predicted: {top1['class']} ({top1['confidence']*100:.1f}%)")
                    print(f"  Status: {status}")
                    print(f"  Top 2:")
                    for i, pred in enumerate(results['top_predictions'], 1):
                        print(f"    {i}. {pred['class']}: {pred['confidence']*100:.1f}%")
                    
                    test_results.append({
                        'expected': class_name,
                        'predicted': top1['class'],
                        'confidence': top1['confidence'],
                        'correct': is_correct
                    })
else:
    print(f"ERROR: Test directory not found: {TEST_DIR}")
    sys.exit(1)

# Summary
print("\n" + "=" * 60)
print("TEST SUMMARY")
print("=" * 60)

if test_results:
    total = len(test_results)
    correct = sum(1 for r in test_results if r['correct'])
    accuracy = (correct / total * 100) if total > 0 else 0
    avg_confidence = sum(r['confidence'] for r in test_results) / total if total > 0 else 0
    
    print(f"Tests performed: {total}")
    print(f"Correct predictions: {correct}/{total}")
    print(f"Test accuracy: {accuracy:.1f}%")
    print(f"Average confidence: {avg_confidence*100:.1f}%")
    
    print("\n" + "=" * 60)
    if accuracy >= 80:
        print("MODEL IS WORKING WELL!")
        print("Accuracy above 80% - Ready for Flutter app!")
    else:
        print("MODEL NEEDS IMPROVEMENT")
        print("Consider training more or adjusting hyperparameters.")
    print("=" * 60)
else:
    print("No test results available.")

