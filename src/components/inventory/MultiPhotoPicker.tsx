import { useEffect, useRef, useState } from 'react';
import {
  Camera,
  ChevronLeft,
  ChevronRight,
  ImagePlus,
  Plus,
  Star,
  X,
} from 'lucide-react';
import clsx from 'clsx';

export const MAX_PRODUCT_PHOTOS = 20;
const LEGACY_PLACEHOLDER_FRAGMENT = '1595777457583';

export function getProductGallery(product: { image?: string; images?: string[] } | null | undefined): string[] {
  if (!product) return [];
  const rawList = Array.isArray(product.images)
    ? product.images.filter((img) => typeof img === 'string' && img.trim() && !img.includes(LEGACY_PLACEHOLDER_FRAGMENT))
    : [];
  if (rawList.length > 0) {
    return rawList.slice(0, MAX_PRODUCT_PHOTOS);
  }
  if (typeof product.image === 'string' && product.image.trim() && !product.image.includes(LEGACY_PLACEHOLDER_FRAGMENT)) {
    return [product.image.trim()];
  }
  return [];
}

async function compressImageFile(file: File): Promise<string> {
  const rawDataUri = await new Promise<string>((resolve, reject) => {
    const reader = new FileReader();
    reader.onloadend = () => resolve(String(reader.result || ''));
    reader.onerror = () => reject(new Error('Failed to read image file'));
    reader.readAsDataURL(file);
  });

  if (!file.type.startsWith('image/') || file.type === 'image/svg+xml' || file.size <= 220 * 1024) {
    return rawDataUri;
  }

  return new Promise<string>((resolve) => {
    const img = new Image();
    img.onload = () => {
      const maxEdge = 1080;
      let { width, height } = img;
      if (width > maxEdge || height > maxEdge) {
        if (width >= height) {
          height = Math.round((height * maxEdge) / width);
          width = maxEdge;
        } else {
          width = Math.round((width * maxEdge) / height);
          height = maxEdge;
        }
      }
      const canvas = document.createElement('canvas');
      canvas.width = width;
      canvas.height = height;
      const ctx = canvas.getContext('2d');
      if (!ctx) {
        resolve(rawDataUri);
        return;
      }
      ctx.drawImage(img, 0, 0, width, height);
      const compressed = canvas.toDataURL('image/jpeg', 0.78);
      resolve(compressed.length < rawDataUri.length ? compressed : rawDataUri);
    };
    img.onerror = () => resolve(rawDataUri);
    img.src = rawDataUri;
  });
}

interface MultiPhotoPickerProps {
  images: string[];
  onChange: (nextImages: string[]) => void;
  maxPhotos?: number;
}

export function MultiPhotoPicker({
  images,
  onChange,
  maxPhotos = MAX_PRODUCT_PHOTOS,
}: MultiPhotoPickerProps) {
  const fileInputRef = useRef<HTMLInputElement>(null);
  const [isDragging, setIsDragging] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [limitNotice, setLimitNotice] = useState<string | null>(null);
  const [urlInput, setUrlInput] = useState('');

  const atLimit = images.length >= maxPhotos;

  const processFiles = async (fileList: FileList | File[]) => {
    const files = Array.from(fileList).filter((f) => f.type.startsWith('image/'));
    if (files.length === 0) return;

    const remaining = maxPhotos - images.length;
    if (remaining <= 0) {
      setLimitNotice(`Maximum ${maxPhotos} photos reached. Remove a photo to add more.`);
      return;
    }

    const accepted = files.slice(0, remaining);
    if (files.length > remaining) {
      setLimitNotice(
        `Maximum ${maxPhotos} photos allowed per product. ${files.length - remaining} extra photo(s) were skipped.`
      );
    } else {
      setLimitNotice(null);
    }

    setIsProcessing(true);
    try {
      const encoded = await Promise.all(accepted.map(compressImageFile));
      onChange([...images, ...encoded.filter(Boolean)]);
    } finally {
      setIsProcessing(false);
      if (fileInputRef.current) {
        fileInputRef.current.value = '';
      }
    }
  };

  const handleFileChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    if (e.target.files && e.target.files.length > 0) {
      void processFiles(e.target.files);
    }
  };

  const handleDrop = (e: React.DragEvent<HTMLDivElement>) => {
    e.preventDefault();
    e.stopPropagation();
    setIsDragging(false);
    if (e.dataTransfer.files && e.dataTransfer.files.length > 0) {
      void processFiles(e.dataTransfer.files);
    }
  };

  const handleAddUrl = () => {
    const trimmed = urlInput.trim();
    if (!trimmed) return;
    if (images.length >= maxPhotos) {
      setLimitNotice(`Maximum ${maxPhotos} photos reached.`);
      return;
    }
    setLimitNotice(null);
    onChange([...images, trimmed]);
    setUrlInput('');
  };

  const handleRemove = (index: number) => {
    setLimitNotice(null);
    onChange(images.filter((_, i) => i !== index));
  };

  const handleSetCover = (index: number) => {
    if (index <= 0 || index >= images.length) return;
    const next = [...images];
    const [chosen] = next.splice(index, 1);
    next.unshift(chosen);
    onChange(next);
  };

  const handleMove = (index: number, direction: -1 | 1) => {
    const target = index + direction;
    if (target < 0 || target >= images.length) return;
    const next = [...images];
    const temp = next[index];
    next[index] = next[target];
    next[target] = temp;
    onChange(next);
  };

  return (
    <div
      className={clsx(
        'space-y-4 rounded-xl border-2 border-dashed p-4 transition-colors',
        isDragging
          ? 'border-brand-600 bg-brand-50/40 dark:bg-emerald-950/20'
          : 'border-gray-200 dark:border-slate-700 bg-gray-50/60 dark:bg-slate-900/40'
      )}
      onDragOver={(e) => {
        e.preventDefault();
        setIsDragging(true);
      }}
      onDragLeave={() => setIsDragging(false)}
      onDrop={handleDrop}
    >
      <input
        ref={fileInputRef}
        type="file"
        multiple
        accept="image/*"
        onChange={handleFileChange}
        className="hidden"
      />

      {/* Counter & Helper Header */}
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div>
          <p className="text-sm font-semibold text-gray-900 dark:text-white flex items-center gap-2">
            <Camera className="w-4 h-4 text-brand-700 dark:text-emerald-400" />
            <span>
              {images.length} / {maxPhotos} photos
            </span>
          </p>
          <p className="text-xs text-gray-500 dark:text-slate-400 mt-0.5">
            First photo is shown as the main Cover on cards and POS. Drag &amp; drop or select multiple files.
          </p>
        </div>

        <div className="flex items-center gap-2">
          {images.length > 0 && (
            <button
              type="button"
              onClick={() => {
                setLimitNotice(null);
                onChange([]);
              }}
              className="px-2.5 py-1.5 rounded-lg border border-gray-200 dark:border-slate-700 text-xs font-medium text-gray-600 dark:text-slate-300 hover:bg-gray-100 dark:hover:bg-slate-800 cursor-pointer"
            >
              Clear All
            </button>
          )}
          <button
            type="button"
            disabled={atLimit || isProcessing}
            onClick={() => fileInputRef.current?.click()}
            className={clsx(
              'inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold transition-colors',
              atLimit || isProcessing
                ? 'bg-gray-200 dark:bg-slate-800 text-gray-400 cursor-not-allowed'
                : 'bg-brand-800 hover:bg-brand-900 text-white cursor-pointer'
            )}
          >
            <ImagePlus className="w-3.5 h-3.5" />
            {isProcessing ? 'Optimizing...' : atLimit ? 'Maximum 20 photos reached' : 'Add Photos'}
          </button>
        </div>
      </div>

      {/* Cap Warning / Status */}
      {(atLimit || limitNotice) && (
        <div className="px-3 py-2 rounded-lg bg-amber-50 dark:bg-amber-950/40 border border-amber-200 dark:border-amber-800 text-xs font-medium text-amber-800 dark:text-amber-300">
          {limitNotice || `Maximum ${maxPhotos} photos reached. Remove a photo to upload another.`}
        </div>
      )}

      {/* Thumbnail Grid */}
      <div className="grid grid-cols-2 sm:grid-cols-4 md:grid-cols-5 gap-3">
        {images.map((src, idx) => (
          <div
            key={`${idx}-${src.slice(0, 32)}`}
            className={clsx(
              'group relative rounded-xl border bg-white dark:bg-slate-900 overflow-hidden shadow-xs flex flex-col',
              idx === 0
                ? 'border-emerald-500 ring-2 ring-emerald-500/20'
                : 'border-gray-200 dark:border-slate-700'
            )}
          >
            <div className="relative h-28 w-full bg-gray-100 dark:bg-slate-800">
              <img
                src={src}
                alt={`Garment photo ${idx + 1}`}
                className="w-full h-full object-cover"
              />

              {/* Cover Badge */}
              {idx === 0 && (
                <span className="absolute top-1.5 left-1.5 px-2 py-0.5 rounded-md bg-emerald-600 text-white text-[10px] font-bold shadow-xs">
                  Cover
                </span>
              )}

              {/* Remove Button */}
              <button
                type="button"
                aria-label={`Remove photo ${idx + 1}`}
                onClick={() => handleRemove(idx)}
                className="absolute top-1.5 right-1.5 w-6 h-6 rounded-full bg-white/95 hover:bg-red-50 text-red-600 border border-red-200 flex items-center justify-center shadow-xs cursor-pointer"
              >
                <X className="w-3.5 h-3.5" />
              </button>
            </div>

            {/* Thumbnail Controls: Reorder & Set as Cover */}
            <div className="p-1.5 flex items-center justify-between gap-1 bg-white dark:bg-slate-900 border-t border-gray-100 dark:border-slate-800">
              <div className="flex items-center gap-0.5">
                <button
                  type="button"
                  disabled={idx === 0}
                  onClick={() => handleMove(idx, -1)}
                  title="Move left"
                  aria-label={`Move photo ${idx + 1} left`}
                  className="p-1 rounded hover:bg-gray-100 dark:hover:bg-slate-800 text-gray-600 dark:text-slate-300 disabled:opacity-30 cursor-pointer disabled:cursor-not-allowed"
                >
                  <ChevronLeft className="w-3.5 h-3.5" />
                </button>
                <button
                  type="button"
                  disabled={idx === images.length - 1}
                  onClick={() => handleMove(idx, 1)}
                  title="Move right"
                  aria-label={`Move photo ${idx + 1} right`}
                  className="p-1 rounded hover:bg-gray-100 dark:hover:bg-slate-800 text-gray-600 dark:text-slate-300 disabled:opacity-30 cursor-pointer disabled:cursor-not-allowed"
                >
                  <ChevronRight className="w-3.5 h-3.5" />
                </button>
              </div>

              {idx > 0 ? (
                <button
                  type="button"
                  onClick={() => handleSetCover(idx)}
                  className="inline-flex items-center gap-1 px-1.5 py-0.5 rounded bg-emerald-50 hover:bg-emerald-100 text-emerald-700 text-[10px] font-bold cursor-pointer"
                >
                  <Star className="w-2.5 h-2.5" />
                  Set as Cover
                </button>
              ) : (
                <span className="text-[10px] font-semibold text-gray-400 pr-1">
                  #{idx + 1}
                </span>
              )}
            </div>
          </div>
        ))}

        {/* Add Photos Slot */}
        <button
          type="button"
          disabled={atLimit || isProcessing}
          onClick={() => fileInputRef.current?.click()}
          className={clsx(
            'min-h-[144px] rounded-xl border-2 border-dashed flex flex-col items-center justify-center p-3 text-center transition-colors',
            atLimit
              ? 'border-gray-200 dark:border-slate-800 bg-gray-100 dark:bg-slate-900/50 text-gray-400 cursor-not-allowed'
              : 'border-gray-300 dark:border-slate-700 bg-white dark:bg-slate-900 hover:border-brand-600 hover:bg-brand-50/30 text-gray-700 dark:text-slate-200 cursor-pointer'
          )}
        >
          <Plus className="w-5 h-5 mb-1.5 text-brand-700 dark:text-emerald-400" />
          <span className="text-xs font-bold">
            {atLimit ? 'Max 20 Reached' : 'Add Photos'}
          </span>
          <span className="text-[10px] text-gray-400 mt-0.5">
            {images.length}/{maxPhotos}
          </span>
        </button>
      </div>

      {/* Optional URL quick-add */}
      <div className="flex flex-col sm:flex-row gap-2 pt-1">
        <input
          type="url"
          value={urlInput}
          disabled={atLimit}
          onChange={(e) => setUrlInput(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Enter') {
              e.preventDefault();
              handleAddUrl();
            }
          }}
          placeholder={
            atLimit
              ? 'Maximum 20 photos reached'
              : 'Optional: paste an image URL (https://...) and click Add'
          }
          className="flex-1 px-3 py-2 bg-white dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-xs focus:outline-none focus:ring-2 focus:ring-brand-500/20 disabled:opacity-60"
        />
        <button
          type="button"
          disabled={atLimit || !urlInput.trim()}
          onClick={handleAddUrl}
          className="px-3.5 py-2 rounded-lg border border-gray-200 dark:border-slate-700 bg-white dark:bg-slate-800 hover:bg-gray-100 text-xs font-semibold text-gray-700 dark:text-slate-200 disabled:opacity-40 cursor-pointer disabled:cursor-not-allowed"
        >
          Add URL
        </button>
      </div>
    </div>
  );
}

interface ProductGalleryViewerProps {
  images: string[];
  productName: string;
  onSetCover?: (index: number) => void;
}

export function ProductGalleryViewer({
  images,
  productName,
  onSetCover,
}: ProductGalleryViewerProps) {
  const [activeIndex, setActiveIndex] = useState(0);

  useEffect(() => {
    if (activeIndex >= images.length) {
      setActiveIndex(Math.max(0, images.length - 1));
    }
  }, [images.length, activeIndex]);

  if (images.length === 0) return null;

  const safeIndex = Math.min(activeIndex, images.length - 1);
  const goPrev = () => setActiveIndex((prev) => (prev <= 0 ? images.length - 1 : prev - 1));
  const goNext = () => setActiveIndex((prev) => (prev >= images.length - 1 ? 0 : prev + 1));

  return (
    <div className="space-y-3">
      {/* Main OLX-Style Viewer */}
      <div className="relative h-72 sm:h-96 w-full rounded-2xl bg-slate-950/95 border border-gray-200 dark:border-slate-800 overflow-hidden flex items-center justify-center">
        <img
          src={images[safeIndex]}
          alt={`${productName || 'Product'} photo ${safeIndex + 1}`}
          className="max-h-full max-w-full object-contain"
        />

        {/* Cover Indicator or Quick Promote */}
        <div className="absolute top-3 left-3 flex items-center gap-2">
          {safeIndex === 0 ? (
            <span className="px-2.5 py-1 rounded-lg bg-emerald-600 text-white text-xs font-bold shadow-sm">
              Cover Photo
            </span>
          ) : (
            onSetCover && (
              <button
                type="button"
                onClick={() => {
                  onSetCover(safeIndex);
                  setActiveIndex(0);
                }}
                className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg bg-white/90 hover:bg-white text-gray-900 text-xs font-bold shadow-sm cursor-pointer"
              >
                <Star className="w-3.5 h-3.5 text-emerald-600" />
                Set as Cover
              </button>
            )
          )}
        </div>

        {/* Counter Pill */}
        <div className="absolute top-3 right-3 px-2.5 py-1 rounded-lg bg-black/70 text-white text-xs font-bold">
          {safeIndex + 1} / {images.length}
        </div>

        {/* Prev / Next Navigation Arrows */}
        {images.length > 1 && (
          <>
            <button
              type="button"
              onClick={goPrev}
              aria-label="Previous photo"
              className="absolute left-3 top-1/2 -translate-y-1/2 w-9 h-9 rounded-full bg-black/60 hover:bg-black/80 text-white flex items-center justify-center transition-colors cursor-pointer"
            >
              <ChevronLeft className="w-5 h-5" />
            </button>
            <button
              type="button"
              onClick={goNext}
              aria-label="Next photo"
              className="absolute right-3 top-1/2 -translate-y-1/2 w-9 h-9 rounded-full bg-black/60 hover:bg-black/80 text-white flex items-center justify-center transition-colors cursor-pointer"
            >
              <ChevronRight className="w-5 h-5" />
            </button>
          </>
        )}
      </div>

      {/* Scrollable Thumbnail Strip */}
      {images.length > 1 && (
        <div className="flex items-center gap-2 overflow-x-auto pb-1">
          {images.map((src, idx) => (
            <button
              key={`thumb-${idx}-${src.slice(0, 24)}`}
              type="button"
              onClick={() => setActiveIndex(idx)}
              aria-label={`View photo ${idx + 1}`}
              className={clsx(
                'relative w-16 h-16 rounded-xl overflow-hidden border-2 shrink-0 cursor-pointer transition-all',
                idx === safeIndex
                  ? 'border-emerald-600 ring-2 ring-emerald-500/30 scale-[1.02]'
                  : 'border-gray-200 dark:border-slate-700 opacity-75 hover:opacity-100'
              )}
            >
              <img
                src={src}
                alt={`Thumbnail ${idx + 1}`}
                className="w-full h-full object-cover"
              />
              {idx === 0 && (
                <span className="absolute bottom-0 inset-x-0 bg-emerald-600/90 text-white text-[9px] font-bold text-center py-0.5">
                  Cover
                </span>
              )}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}
