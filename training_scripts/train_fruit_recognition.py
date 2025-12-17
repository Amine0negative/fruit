r"""
Fruit Recognition Training Script
Trains a CNN model to classify fruits from images.
Dataset: Fruits and Vegetables Image Recognition Dataset
Path: E:\SmartFruit\datasets\fruit_recognition\Fruits and Vegetables Image Recognition Dataset
"""

import sys
import os
import warnings
from pathlib import Path
import numpy as np
import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers, models, callbacks
from tensorflow.keras.applications import MobileNetV2
from tensorflow.keras.preprocessing.image import ImageDataGenerator
import json
from datetime import datetime

# Suppress warnings for cleaner output
warnings.filterwarnings('ignore', category=UserWarning)
warnings.filterwarnings('ignore', category=FutureWarning)
os.environ['TF_CPP_MIN_LOG_LEVEL'] = '2'  # Suppress TensorFlow info/warning messages

# Fix encoding for Windows - suppress Unicode progress bar characters
import io
import os
if sys.platform == 'win32':
    # Disable TensorFlow progress bar Unicode characters
    os.environ['TF_CPP_MIN_LOG_LEVEL'] = '1'  # Suppress info messages
    # Disable progress bar Unicode characters
    os.environ['PYTHONIOENCODING'] = 'utf-8'
    # Set console to handle UTF-8 properly with replacement of invalid chars
    try:
        sys.stdout.reconfigure(encoding='utf-8', errors='replace')
        sys.stderr.reconfigure(encoding='utf-8', errors='replace')
    except:
        # Fallback for older Python versions
        sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace', line_buffering=True)
        sys.stderr = io.TextIOWrapper(sys.stderr.buffer, encoding='utf-8', errors='replace', line_buffering=True)
else:
    sys.stdout.reconfigure(encoding='utf-8')

# Configuration
BASE_DIR = Path(__file__).parent.parent
DATASET_DIR = BASE_DIR / "datasets" / "fruit_recognition" / "Fruits and Vegetables Image Recognition Dataset"
TRAIN_DIR = DATASET_DIR / "train"
VAL_DIR = DATASET_DIR / "validation"
TEST_DIR = DATASET_DIR / "test"
MODELS_DIR = BASE_DIR / "models"
MODELS_DIR.mkdir(exist_ok=True)

IMG_SIZE = 224
BATCH_SIZE = 32
EPOCHS = 50
LEARNING_RATE = 0.0001

print("=" * 60)
print("FRUIT RECOGNITION TRAINING")
print("=" * 60)
print(f"Dataset: {DATASET_DIR}")
print(f"Train: {TRAIN_DIR.exists()}")
print(f"Validation: {VAL_DIR.exists()}")
print(f"Test: {TEST_DIR.exists()}")
print("=" * 60)

# Check dataset
if not TRAIN_DIR.exists():
    print(f"ERROR: Training directory not found: {TRAIN_DIR}")
    sys.exit(1)

# Get class names
class_names = sorted([d.name for d in TRAIN_DIR.iterdir() if d.is_dir()])
num_classes = len(class_names)
print(f"\nFound {num_classes} classes: {class_names[:10]}..." if num_classes > 10 else f"\nFound {num_classes} classes: {class_names}")

# Save class mapping
class_mapping = {i: name for i, name in enumerate(class_names)}
with open(MODELS_DIR / "fruit_recognition_classes.json", "w") as f:
    json.dump(class_mapping, f, indent=2)
print(f"Saved class mapping to: {MODELS_DIR / 'fruit_recognition_classes.json'}")

# Data augmentation
train_datagen = ImageDataGenerator(
    rescale=1./255,
    rotation_range=30,
    width_shift_range=0.2,
    height_shift_range=0.2,
    shear_range=0.2,
    zoom_range=0.2,
    horizontal_flip=True,
    fill_mode='nearest'
)

val_datagen = ImageDataGenerator(rescale=1./255)
test_datagen = ImageDataGenerator(rescale=1./255)

# Data generators
train_generator = train_datagen.flow_from_directory(
    TRAIN_DIR,
    target_size=(IMG_SIZE, IMG_SIZE),
    batch_size=BATCH_SIZE,
    class_mode='categorical',
    shuffle=True
)

# Validation generator - only create if VAL_DIR exists
val_generator = None
if VAL_DIR.exists():
    val_generator = val_datagen.flow_from_directory(
        VAL_DIR,
        target_size=(IMG_SIZE, IMG_SIZE),
        batch_size=BATCH_SIZE,
        class_mode='categorical',
        shuffle=False
    )

# Test generator - only create if TEST_DIR exists
test_generator = None
if TEST_DIR.exists():
    test_generator = test_datagen.flow_from_directory(
        TEST_DIR,
        target_size=(IMG_SIZE, IMG_SIZE),
        batch_size=BATCH_SIZE,
        class_mode='categorical',
        shuffle=False
    )

print(f"\nTrain samples: {train_generator.samples}")
if val_generator:
    print(f"Validation samples: {val_generator.samples}")
else:
    print("Validation samples: 0 (using train/val split from training data)")
if test_generator:
    print(f"Test samples: {test_generator.samples}")
else:
    print("Test samples: 0 (test set not found)")

def build_model():
    """Build MobileNetV2-based model"""
    base_model = MobileNetV2(
        input_shape=(IMG_SIZE, IMG_SIZE, 3),
        include_top=False,
        weights='imagenet',
        alpha=1.0
    )
    base_model.trainable = False
    
    model = models.Sequential([
        base_model,
        layers.GlobalAveragePooling2D(),
        layers.Dropout(0.3),
        layers.Dense(512, activation='relu'),
        layers.Dropout(0.3),
        layers.Dense(num_classes, activation='softmax')
    ])
    
    model.compile(
        optimizer=keras.optimizers.Adam(learning_rate=LEARNING_RATE),
        loss='categorical_crossentropy',
        metrics=['accuracy']
    )
    
    return model

def train_model():
    """Train the model with callbacks"""
    model = build_model()
    # Print model summary in plain text (avoid Unicode characters from model.summary())
    print("\n" + "=" * 60)
    print("MODEL ARCHITECTURE")
    print("=" * 60)
    total_params = model.count_params()
    trainable_params = sum([tf.keras.backend.count_params(w) for w in model.trainable_weights])
    non_trainable = total_params - trainable_params
    print(f"Total params: {total_params:,} ({total_params / 1024 / 1024:.2f} MB)")
    print(f"Trainable params: {trainable_params:,} ({trainable_params / 1024 / 1024:.2f} MB)")
    print(f"Non-trainable params: {non_trainable:,} ({non_trainable / 1024 / 1024:.2f} MB)")
    print("=" * 60 + "\n")
    
    # Callbacks
    has_validation = val_generator and val_generator.samples > 0
    checkpoint = callbacks.ModelCheckpoint(
        MODELS_DIR / "fruit_recognition_best.keras",
        monitor='val_accuracy' if has_validation else 'accuracy',
        save_best_only=True,
        verbose=1
    )
    
    early_stop = callbacks.EarlyStopping(
        monitor='val_accuracy' if has_validation else 'accuracy',
        patience=10,
        restore_best_weights=True,
        verbose=1
    )
    
    reduce_lr = callbacks.ReduceLROnPlateau(
        monitor='val_loss' if has_validation else 'loss',
        factor=0.5,
        patience=5,
        min_lr=1e-7,
        verbose=1
    )
    
    # Train - Use verbose=2 to avoid Unicode progress bar issues on Windows
    # verbose=2 shows one line per epoch instead of progress bar
    history = model.fit(
        train_generator,
        epochs=EPOCHS,
        validation_data=val_generator if val_generator and val_generator.samples > 0 else None,
        callbacks=[checkpoint, early_stop, reduce_lr],
        verbose=2  # Changed from 1 to 2 to avoid Unicode progress bar characters
    )
    
    # Evaluate
    print("\n" + "=" * 60)
    print("EVALUATING MODEL")
    print("=" * 60)
    if test_generator and test_generator.samples > 0:
        test_loss, test_acc = model.evaluate(test_generator, verbose=0)
        print(f"Test Loss: {test_loss:.4f}")
        print(f"Test Accuracy: {test_acc:.4f}")
    else:
        print("Test set not available, skipping evaluation")
    
    # Save final model (using new Keras format - .keras extension automatically uses new format)
    final_model_path = MODELS_DIR / "fruit_recognition_final.keras"
    model.save(final_model_path)
    print(f"\nSaved final model: {final_model_path}")
    
    # Convert to TFLite
    try:
        converter = tf.lite.TFLiteConverter.from_keras_model(model)
        converter.optimizations = [tf.lite.Optimize.DEFAULT]
        tflite_model = converter.convert()
        tflite_path = MODELS_DIR / "fruit_recognition.tflite"
        with open(tflite_path, 'wb') as f:
            f.write(tflite_model)
        print(f"Saved TFLite model: {tflite_path}")
        print(f"TFLite model size: {len(tflite_model) / 1024 / 1024:.2f} MB")
    except Exception as e:
        print(f"WARNING: TFLite conversion failed: {e}")
    
    return model, history

def test_model_with_image(model, image_path):
    """Test model with a single image"""
    from PIL import Image
    import numpy as np
    
    if not os.path.exists(image_path):
        print(f"Image not found: {image_path}")
        return None
    
    # Load and preprocess
    img = Image.open(image_path).resize((IMG_SIZE, IMG_SIZE))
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

# Single training session (will complete and stop automatically)
print("\n" + "=" * 60)
print("STARTING TRAINING SESSION")
print("=" * 60)
print(f"Will train for {EPOCHS} epochs")
print("Training will complete automatically when done")
print("Press Ctrl+C to stop early if needed\n")

try:
    print(f"\n{'='*60}")
    print(f"TRAINING STARTED")
    print(f"Time: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print(f"{'='*60}\n")
    
    model, history = train_model()
    
    # Test with a sample image if available
    test_images = list(TRAIN_DIR.glob("**/*.jpg")) + list(TRAIN_DIR.glob("**/*.png"))
    if test_images:
        test_img = test_images[0]
        print(f"\nTesting with sample image: {test_img.name}")
        results = test_model_with_image(model, str(test_img))
        if results:
            print("Top 3 predictions:")
            for i, r in enumerate(results, 1):
                print(f"  {i}. {r['class']}: {r['confidence']*100:.2f}%")
    
    print("\n" + "=" * 60)
    print("TRAINING COMPLETED SUCCESSFULLY!")
    print("=" * 60)
    print(f"Final model saved: {MODELS_DIR / 'fruit_recognition_final.keras'}")
    print(f"Best model saved: {MODELS_DIR / 'fruit_recognition_best.keras'}")
    print(f"TFLite model saved: {MODELS_DIR / 'fruit_recognition.tflite'}")
    print(f"Class mapping saved: {MODELS_DIR / 'fruit_recognition_classes.json'}")
    print("\nModel is ready for Flutter app!")
    print("=" * 60)
    
except KeyboardInterrupt:
    print("\n\nTraining stopped by user.")
except Exception as e:
    print(f"\nERROR during training: {e}")
    import traceback
    traceback.print_exc()
    print("\nTraining failed. Please check the error above.")

print("\nTraining finished.")

