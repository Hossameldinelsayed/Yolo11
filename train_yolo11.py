from ultralytics import YOLO

def main():
    # 1) استخدم نموذج YOLO11 الخفيف كنقطة بداية
    model = YOLO("yolo11n.pt")  # هيتحمل أوتوماتيك أول مرة

    # 2) تدريب على داتا MATLAB الموصوفة في yolo11_vehicles.yaml
    model.train(
        data="yolo11_vehicles.yaml",   # ملف الـ YAML اللي عملناه
        epochs=100,                    # عدد الـ epochs
        imgsz=1024,                    # حجم الصورة أثناء التدريب
        batch=8,                       # Batch size (ممكن تقلله لو الجهاز تقيل)
        project="yolo11_runs",         # فولدر هيتخلق ويتحط جواه النتائج
        name="vehicles_y11n",          # اسم التجربة
        device="cpu",                  # اشتغل على الـ CPU (مفيش CUDA)
        workers=0                      # 0 عشان نتفادى مشاكل الـ dataloader على ويندوز
    )

if __name__ == "__main__":
    main()
