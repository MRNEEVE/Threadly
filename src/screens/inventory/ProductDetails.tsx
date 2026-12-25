import { ChevronLeft, Plus, X } from 'lucide-react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { useState, useEffect } from 'react';
import { Card, CardContent, CardHeader, CardTitle } from '../../components/ui/Card';
import { Button } from '../../components/ui/Button';
import {
  MultiPhotoPicker,
  ProductGalleryViewer,
  getProductGallery,
} from '../../components/inventory/MultiPhotoPicker';
import { authFetch } from '../../utils/api';
import {
  OUTFIT_GENDER_OPTIONS,
  getCategoriesForOutfitGender,
  inferOutfitGenderFromBusiness,
  resolveCategoryForGenderSwitch,
  type OutfitGender,
} from '../../constants/categories';

export default function ProductDetails() {
  const { id } = useParams();
  const navigate = useNavigate();
  const [productId, setProductId] = useState('');
  const [name, setName] = useState('');
  const [outfitGender, setOutfitGender] = useState<OutfitGender>('UNISEX');
  const [category, setCategory] = useState('');
  const [price, setPrice] = useState(0);
  const [costPrice, setCostPrice] = useState(0);
  const [stock, setStock] = useState(0);
  const [isLoading, setIsLoading] = useState(true);
  const [isSaving, setIsSaving] = useState(false);
  
  const [variants, setVariants] = useState<any[]>([]);
  const [images, setImages] = useState<string[]>([]);

  const availableCategories = getCategoriesForOutfitGender(outfitGender);

  const handleOutfitGenderChange = (nextGender: OutfitGender) => {
    setCategory((prev) => resolveCategoryForGenderSwitch(outfitGender, nextGender, prev));
    setOutfitGender(nextGender);
  };

  useEffect(() => {
    const fetchProductAndBusiness = async () => {
      try {
        const [prodRes, bizRes] = await Promise.all([
          authFetch(`/api/products/${id}`),
          authFetch('/api/business'),
        ]);

        if (bizRes.ok) {
          const bizData = await bizRes.json();
          setOutfitGender(inferOutfitGenderFromBusiness(bizData));
        }

        if (prodRes.ok) {
          const data = await prodRes.json();
          setProductId(data.productId || '');
          setName(data.name || '');
          setCategory(data.category || '');
          setPrice(data.price || 0);
          setCostPrice(data.costPrice || 0);
          setStock(data.stock || 0);
          setImages(getProductGallery(data));
          setVariants(data.variants || []);
        } else {
          // If product not found (e.g. wiped from memory db), redirect back
          navigate('/products');
        }
      } catch (err) {
        console.error(err);
        navigate('/products');
      } finally {
        setIsLoading(false);
      }
    };
    if (id) {
      fetchProductAndBusiness();
    }
  }, [id]);

  const handleSetCover = (idx: number) => {
    if (idx <= 0 || idx >= images.length) return;
    const next = [...images];
    const [picked] = next.splice(idx, 1);
    next.unshift(picked);
    setImages(next);
  };

  const addVariant = () => {
    setVariants([...variants, { name: 'Size', values: '' }]);
  };

  const removeVariant = (indexToRemove: number) => {
    setVariants(variants.filter((_, index) => index !== indexToRemove));
  };

  const updateVariant = (index: number, field: 'name' | 'values', value: string) => {
    const newVariants = [...variants];
    newVariants[index][field] = value;
    setVariants(newVariants);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setIsSaving(true);
    try {
      const res = await authFetch(`/api/products/${id}`, {
        method: 'PUT',
        body: JSON.stringify({
          productId: productId.trim(),
          name,
          category,
          price,
          costPrice,
          stock,
          image: images[0] || '',
          images,
          variants
        })
      });
      if (res.ok) {
        navigate('/products');
      } else {
        const errData = await res.json();
        alert('Failed to update product: ' + errData.message);
      }
    } catch (err) {
      console.error(err);
      alert('An error occurred while updating the product');
    } finally {
      setIsSaving(false);
    }
  };

  if (isLoading) {
    return <div className="p-8 text-center text-gray-500">Loading product details...</div>;
  }

  return (
    <div className="space-y-6 max-w-4xl">
      {/* Header */}
      <div className="flex items-center gap-4">
        <Link to="/products" className="p-2 border border-gray-200 rounded-lg hover:bg-gray-50 transition-colors">
          <ChevronLeft className="w-5 h-5 text-gray-600" />
        </Link>
        <div>
          <h1 className="text-2xl font-bold text-gray-900 tracking-tight">Product Gallery &amp; Details</h1>
          <p className="text-gray-500 text-sm mt-1">View photos, reorder cover image, and update product details.</p>
        </div>
      </div>

      {images.length > 0 && (
        <Card>
          <CardHeader>
            <CardTitle>Photo Gallery ({images.length} / 20)</CardTitle>
          </CardHeader>
          <CardContent>
            <ProductGalleryViewer
              images={images}
              productName={name}
              onSetCover={handleSetCover}
            />
          </CardContent>
        </Card>
      )}

      <form onSubmit={handleSubmit} className="space-y-6">
        <Card>
          <CardHeader>
            <CardTitle>Basic Details</CardTitle>
          </CardHeader>
          <CardContent className="space-y-4">
            {/* ID & Name Row */}
            <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">Product ID / Code</label>
                <input 
                  type="text" 
                  value={productId}
                  onChange={(e) => setProductId(e.target.value)}
                  required
                  placeholder="e.g. PRD-1001 or KRT-01"
                  className="w-full px-4 py-2 bg-gray-50 border border-gray-200 rounded-lg text-sm font-medium text-gray-900 focus:outline-none focus:ring-2 focus:ring-brand-500/20 focus:border-brand-500"
                />
              </div>
              <div className="md:col-span-2">
                <label className="block text-sm font-medium text-gray-700 mb-1">Product Name</label>
                <input 
                  type="text" 
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  required
                  className="w-full px-4 py-2 bg-gray-50 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-brand-500/20 focus:border-brand-500"
                />
              </div>
            </div>

            {/* Outfit Type & Category Row */}
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">Outfit Type</label>
                <select
                  value={outfitGender}
                  onChange={(e) => handleOutfitGenderChange(e.target.value as OutfitGender)}
                  className="w-full px-4 py-2 bg-gray-50 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-brand-500/20 focus:border-brand-500"
                >
                  {OUTFIT_GENDER_OPTIONS.map((opt) => (
                    <option key={opt.value} value={opt.value}>{opt.label}</option>
                  ))}
                </select>
              </div>

              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">Category</label>
                <select 
                  value={category}
                  onChange={(e) => setCategory(e.target.value)}
                  className="w-full px-4 py-2 bg-gray-50 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-brand-500/20 focus:border-brand-500"
                >
                  <option value="">Select Category</option>
                  {availableCategories.map((cat) => (
                    <option key={cat} value={cat}>{cat}</option>
                  ))}
                  {category && !availableCategories.includes(category) && (
                    <option value={category}>{category}</option>
                  )}
                </select>
              </div>
            </div>

            {/* Pricing & Stock Row */}
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">

              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">Price (Rs)</label>
                <input 
                  type="number" 
                  value={price}
                  onChange={(e) => setPrice(parseInt(e.target.value) || 0)}
                  className="w-full px-4 py-2 bg-gray-50 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-brand-500/20 focus:border-brand-500"
                />
              </div>

              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">Cost Price (Rs) - optional</label>
                <input 
                  type="number" 
                  value={costPrice}
                  onChange={(e) => setCostPrice(parseInt(e.target.value) || 0)}
                  className="w-full px-4 py-2 bg-gray-50 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-brand-500/20 focus:border-brand-500"
                />
              </div>

              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">Stock</label>
                <input 
                  type="number" 
                  value={stock}
                  onChange={(e) => setStock(parseInt(e.target.value) || 0)}
                  className="w-full px-4 py-2 bg-gray-50 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-brand-500/20 focus:border-brand-500"
                />
              </div>
            </div>
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>Manage Photos (Up to 20)</CardTitle>
          </CardHeader>
          <CardContent>
            <MultiPhotoPicker images={images} onChange={setImages} />
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>Variants</CardTitle>
          </CardHeader>
          <CardContent className="space-y-4">
            {variants.map((variant, index) => (
              <div key={index} className="flex items-center gap-4">
                <div className="flex-1">
                  <label className="block text-sm font-medium text-gray-700 mb-1">Option Name</label>
                  <select 
                    value={variant.name}
                    onChange={(e) => updateVariant(index, 'name', e.target.value)}
                    className="w-full px-4 py-2 bg-gray-50 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-brand-500/20 focus:border-brand-500"
                  >
                    <option value="Size">Size</option>
                    <option value="Color">Color</option>
                    <option value="Material">Material</option>
                  </select>
                </div>
                <div className="flex-1">
                  <label className="block text-sm font-medium text-gray-700 mb-1">Option Values</label>
                  <input 
                    type="text" 
                    list={`suggestions-edit-${index}`}
                    value={variant.values}
                    onChange={(e) => updateVariant(index, 'values', e.target.value)}
                    placeholder={
                      variant.name === 'Size' ? "e.g. S, M, L, XL" :
                      variant.name === 'Color' ? "e.g. Red, Blue, Black" :
                      "e.g. Cotton, Denim, Leather"
                    }
                    className="w-full px-4 py-2 bg-gray-50 border border-gray-200 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-brand-500/20 focus:border-brand-500"
                  />
                  <datalist id={`suggestions-edit-${index}`}>
                    {variant.name === 'Size' && (
                      <>
                        <option value="S, M, L, XL" />
                        <option value="28, 30, 32, 34" />
                        <option value="Free Size" />
                      </>
                    )}
                    {variant.name === 'Color' && (
                      <>
                        <option value="Black, White, Grey" />
                        <option value="Red, Blue, Green" />
                        <option value="Navy, Olive, Maroon" />
                      </>
                    )}
                    {variant.name === 'Material' && (
                      <>
                        <option value="100% Cotton" />
                        <option value="Denim" />
                        <option value="Polyester Blend" />
                        <option value="Leather" />
                      </>
                    )}
                  </datalist>
                </div>
                {variants.length > 1 && (
                  <div className="pt-6">
                    <button 
                      type="button" 
                      onClick={() => removeVariant(index)}
                      className="p-2 text-gray-400 hover:text-red-500 transition-colors"
                    >
                      <X className="w-5 h-5" />
                    </button>
                  </div>
                )}
              </div>
            ))}
            
            <Button type="button" onClick={addVariant} variant="outline" className="gap-2 text-sm mt-2">
              <Plus className="w-4 h-4" />
              Add another option
            </Button>
          </CardContent>
        </Card>

        <div className="flex justify-end gap-3 pt-4 border-t border-gray-200">
          <Link to="/products">
            <Button type="button" variant="outline">Cancel</Button>
          </Link>
          <Button type="submit" variant="primary" disabled={isSaving}>
            {isSaving ? 'Updating...' : 'Update Product'}
          </Button>
        </div>
      </form>
    </div>
  );
}
