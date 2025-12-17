r"""
Disease Detection Training Script
Trains a CNN model to detect plant diseases from leaf images.
Dataset: PlantVillage Dataset
Path: E:\SmartFruit\datasets\disease leaf plants\diseased\plantvillage dataset\color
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
import shutil
from datetime import datetime

# Fix encoding for Windows
sys.stdout.reconfigure(encoding='utf-8')
sys.stderr.reconfigure(encoding='utf-8')

# Suppress warnings
os.environ['TF_CPP_MIN_LOG_LEVEL'] = '1'
warnings.filterwarnings("ignore", category=UserWarning, module='PIL')

# Configuration
BASE_DIR = Path(__file__).parent.parent
DATASET_DIR = BASE_DIR / "datasets" / "disease leaf plants" / "diseased" / "plantvillage dataset" / "color"
MODELS_DIR = BASE_DIR / "models"
MODELS_DIR.mkdir(exist_ok=True)

IMG_SIZE = 224
BATCH_SIZE = 32
EPOCHS = 50
LEARNING_RATE = 0.0001

print("=" * 60)
print("DISEASE DETECTION TRAINING")
print("=" * 60)
print(f"Dataset: {DATASET_DIR}")
print("=" * 60)

# Check dataset
if not DATASET_DIR.exists():
    print(f"ERROR: Dataset directory not found: {DATASET_DIR}")
    sys.exit(1)

# Organize data into train/val/test if needed
TRAIN_DIR = DATASET_DIR / "train"
VAL_DIR = DATASET_DIR / "val"
TEST_DIR = DATASET_DIR / "test"

def organize_dataset():
    """Organize disease classes into train/val/test splits"""
    if TRAIN_DIR.exists() and VAL_DIR.exists() and TEST_DIR.exists():
        print("Dataset already organized.")
        return
    
    print("Organizing dataset into train/val/test splits...")
    
    # Get all disease class folders
    disease_classes = [d for d in DATASET_DIR.iterdir() if d.is_dir() and d.name not in ['train', 'val', 'test']]
    print(f"Found {len(disease_classes)} disease classes")
    
    # Create split directories
    for split_dir in [TRAIN_DIR, VAL_DIR, TEST_DIR]:
        for class_dir in disease_classes:
            (split_dir / class_dir.name).mkdir(parents=True, exist_ok=True)
    
    # Split each class (70/15/15)
    for class_dir in disease_classes:
        images = list(class_dir.glob("*.jpg")) + list(class_dir.glob("*.png")) + list(class_dir.glob("*.JPG")) + list(class_dir.glob("*.jpeg"))
        np.random.shuffle(images)
        
        n = len(images)
        train_end = int(n * 0.7)
        val_end = train_end + int(n * 0.15)
        
        # Copy to train
        for img in images[:train_end]:
            shutil.copy2(img, TRAIN_DIR / class_dir.name / img.name)
        
        # Copy to val
        for img in images[train_end:val_end]:
            shutil.copy2(img, VAL_DIR / class_dir.name / img.name)
        
        # Copy to test
        for img in images[val_end:]:
            shutil.copy2(img, TEST_DIR / class_dir.name / img.name)
        
        print(f"{class_dir.name}: Train={train_end}, Val={val_end-train_end}, Test={n-val_end}")

# Organize dataset
organize_dataset()

# Get class names
class_names = sorted([d.name for d in TRAIN_DIR.iterdir() if d.is_dir()])
num_classes = len(class_names)
print(f"\nFound {num_classes} disease classes: {class_names[:10]}..." if num_classes > 10 else f"\nFound {num_classes} classes: {class_names}")

# Save class mapping
class_mapping = {i: name for i, name in enumerate(class_names)}
with open(MODELS_DIR / "disease_detection_classes.json", "w") as f:
    json.dump(class_mapping, f, indent=2)
print(f"Saved class mapping to: {MODELS_DIR / 'disease_detection_classes.json'}")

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

# Check if validation/test exist and have images
val_generator = None
test_generator = None

if VAL_DIR.exists() and len(list(VAL_DIR.glob("**/*.jpg"))) + len(list(VAL_DIR.glob("**/*.png"))) + len(list(VAL_DIR.glob("**/*.JPG"))) + len(list(VAL_DIR.glob("**/*.jpeg"))) > 0:
    val_generator = val_datagen.flow_from_directory(
        VAL_DIR,
        target_size=(IMG_SIZE, IMG_SIZE),
        batch_size=BATCH_SIZE,
        class_mode='categorical',
        shuffle=False
    )

if TEST_DIR.exists() and len(list(TEST_DIR.glob("**/*.jpg"))) + len(list(TEST_DIR.glob("**/*.png"))) + len(list(TEST_DIR.glob("**/*.JPG"))) + len(list(TEST_DIR.glob("**/*.jpeg"))) > 0:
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
if test_generator:
    print(f"Test samples: {test_generator.samples}")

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
    
    # Print model summary in plain text
    print("\n" + "=" * 60)
    print("MODEL ARCHITECTURE")
    print("=" * 60)
    total_params = model.count_params()
    print(f"Total parameters: {total_params:,}")
    print(f"Trainable parameters: {sum([tf.keras.backend.count_params(w) for w in model.trainable_weights]):,}")
    print(f"Non-trainable parameters: {sum([tf.keras.backend.count_params(w) for w in model.non_trainable_weights]):,}")
    print("=" * 60 + "\n")
    
    # Determine monitor metric
    monitor_metric = 'val_accuracy' if val_generator and val_generator.samples > 0 else 'accuracy'
    monitor_loss = 'val_loss' if val_generator and val_generator.samples > 0 else 'loss'
    
    # Callbacks
    checkpoint = callbacks.ModelCheckpoint(
        MODELS_DIR / "disease_detection_best.keras",
        monitor=monitor_metric,
        save_best_only=True,
        verbose=1
    )
    
    early_stop = callbacks.EarlyStopping(
        monitor=monitor_metric,
        patience=10,
        restore_best_weights=True,
        verbose=1
    )
    
    reduce_lr = callbacks.ReduceLROnPlateau(
        monitor=monitor_loss,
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
    final_model_path = MODELS_DIR / "disease_detection_final.keras"
    model.save(final_model_path)
    print(f"\nSaved final model: {final_model_path}")
    
    # Convert to TFLite
    try:
        converter = tf.lite.TFLiteConverter.from_keras_model(model)
        converter.optimizations = [tf.lite.Optimize.DEFAULT]
        tflite_model = converter.convert()
        tflite_path = MODELS_DIR / "disease_detection.tflite"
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

# Start training
print("\n" + "=" * 60)
print("STARTING TRAINING")
print("=" * 60)
print(f"Time: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
print("=" * 60 + "\n")

try:
    model, history = train_model()
    
    # Test with a sample image if available
    test_images = list(TRAIN_DIR.glob("**/*.jpg")) + list(TRAIN_DIR.glob("**/*.png")) + list(TRAIN_DIR.glob("**/*.JPG"))
    if test_images:
        test_img = test_images[0]
        print(f"\nTesting with sample image: {test_img.name}")
        results = test_model_with_image(model, str(test_img))
        if results:
            print("Top 3 predictions:")
            for i, r in enumerate(results, 1):
                print(f"  {i}. {r['class']}: {r['confidence']*100:.2f}%")
    
    print("\n" + "=" * 60)
    print("TRAINING COMPLETED SUCCESSFULLY")
    print("=" * 60)
    
except KeyboardInterrupt:
    print("\n\nTraining stopped by user.")
except Exception as e:
    print(f"\nERROR during training: {e}")
    import traceback
    traceback.print_exc()

print("\nTraining finished.")

