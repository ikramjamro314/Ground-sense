"""
GroundSense ML — Scikit-Learn Model Exporter to Mobile Asset JSON
Use this script in Google Colab, Jupyter, or locally to export your trained
scikit-learn Pipeline (SimpleImputer + StandardScaler + RandomForestClassifier)
into the JSON tree format executed by the GroundSense Flutter app.
"""

import json
from pathlib import Path
import numpy as np

def export_pipeline_to_json(model_path, metadata_path, output_json_path):
    import joblib

    print(f"Loading pipeline from {model_path}...")
    pipeline = joblib.load(model_path)

    with open(metadata_path, "r", encoding="utf-8") as f:
        metadata = json.load(f)

    # 1. Extract Preprocessor Parameters (StandardScaler)
    preprocessor = pipeline.named_steps["preprocessor"]
    num_pipe = preprocessor.named_transformers_["numeric"]
    scaler = num_pipe.named_steps["scaler"]
    imputer = num_pipe.named_steps["imputer"]

    scaler_means = [float(x) for x in scaler.mean_]
    scaler_scales = [float(x) for x in scaler.scale_]
    imputer_medians = [float(x) for x in imputer.statistics_]

    # 2. Extract RandomForestClassifier Estimators
    rf = pipeline.named_steps["model"]
    classes = [str(c) for c in rf.classes_]

    trees_json = []
    for i, estimator in enumerate(rf.estimators_):
        tree = estimator.tree_
        node_count = tree.node_count
        children_left = tree.children_left.tolist()
        children_right = tree.children_right.tolist()
        feature = tree.feature.tolist()
        threshold = [float(t) for t in tree.threshold.tolist()]
        values = tree.value # shape: (node_count, 1, n_classes)

        nodes = []
        for n in range(node_count):
            val_dist = values[n][0]
            total_samples = float(np.sum(val_dist))
            probs = [float(v / total_samples) if total_samples > 0 else 0.0 for v in val_dist]

            nodes.append({
                "feature": int(feature[n]), # -2 or -1 if leaf
                "threshold": float(threshold[n]),
                "left": int(children_left[n]),
                "right": int(children_right[n]),
                "probs": probs
            })

        trees_json.append({"nodes": nodes})

    model_export = {
        "model_name": metadata.get("model_name", "Random Forest"),
        "task": metadata.get("task", "water_quality_classification"),
        "features": metadata.get("feature_order", ["pH", "TDS (mg/L)", "Temp (°C)"]),
        "classes": classes,
        "imputer_medians": imputer_medians,
        "scaler_means": scaler_means,
        "scaler_scales": scaler_scales,
        "n_estimators": len(trees_json),
        "test_metrics": metadata.get("test_metrics", {}),
        "trees": trees_json
    }

    with open(output_json_path, "w", encoding="utf-8") as f:
        json.dump(model_export, f, indent=2)

    print(f"Successfully exported {len(trees_json)} decision trees to {output_json_path}!")

if __name__ == "__main__":
    current_dir = Path(__file__).parent
    model_file = current_dir / "water_quality_model.pkl"
    meta_file = current_dir / "model_metadata.json"
    output_file = current_dir.parent / "assets" / "models" / "water_quality_model.json"
    
    try:
        export_pipeline_to_json(model_file, meta_file, output_file)
    except Exception as e:
        print("Note: To run locally, ensure joblib and scikit-learn are installed in your Python environment.")
        print(f"Error: {e}")
