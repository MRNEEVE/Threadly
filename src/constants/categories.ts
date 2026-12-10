export const PRODUCT_CATEGORIES = [
  'T-Shirts',
  'Shirts',
  'Kurtas',
  'Shalwar Kameez',
  'Jeans',
  'Trousers',
  'Dresses',
  'Jackets',
  'Hoodies & Sweatshirts',
  'Suits & Blazers',
  'Unstitched Fabric',
  'Abayas & Hijabs',
  'Activewear',
  'Sleepwear & Loungewear',
  'Accessories',
] as const;

export type ProductCategory = (typeof PRODUCT_CATEGORIES)[number];

export type OutfitGender = 'MEN' | 'WOMEN' | 'UNISEX';

export const OUTFIT_GENDER_OPTIONS: ReadonlyArray<{
  value: OutfitGender;
  label: string;
}> = [
  { value: 'MEN', label: "Men's Outfit" },
  { value: 'WOMEN', label: "Women's Outfit" },
  { value: 'UNISEX', label: 'Unisex / Both' },
];

export const MENS_OUTFIT_CATEGORIES = [
  'Shirts',
  'T-Shirts',
  'Trousers/Jeans',
  'Shalwar Kameez',
  'Kurta',
  'Jackets/Hoodies',
  'Suits/Blazers',
  'Footwear',
  "Men's Accessories",
] as const;

export const WOMENS_OUTFIT_CATEGORIES = [
  'Unstitched',
  'Pret/Ready-to-Wear',
  'Kurtis',
  'Abayas',
  'Shawls/Dupattas',
  'Dresses',
  'Trousers/Palazzo',
  'Footwear',
  "Women's Accessories",
] as const;

export const UNISEX_OUTFIT_CATEGORIES = [
  ...MENS_OUTFIT_CATEGORIES,
  ...WOMENS_OUTFIT_CATEGORIES.filter(
    (category) => !(MENS_OUTFIT_CATEGORIES as readonly string[]).includes(category)
  ),
] as const;

export function getCategoriesForOutfitGender(gender: OutfitGender | ''): readonly string[] {
  if (gender === 'MEN') return MENS_OUTFIT_CATEGORIES;
  if (gender === 'WOMEN') return WOMENS_OUTFIT_CATEGORIES;
  if (gender === 'UNISEX') return UNISEX_OUTFIT_CATEGORIES;
  return [];
}

/**
 * Returns the category to keep when switching outfit gender, resetting
 * selections when switching directly between Men's and Women's or when the
 * previously selected category is not valid for the new gender.
 */
export function resolveCategoryForGenderSwitch(
  prevGender: OutfitGender | '',
  nextGender: OutfitGender,
  currentCategory: string
): string {
  const nextCategories = getCategoriesForOutfitGender(nextGender);
  if (
    (prevGender === 'MEN' && nextGender === 'WOMEN') ||
    (prevGender === 'WOMEN' && nextGender === 'MEN') ||
    !nextCategories.includes(currentCategory)
  ) {
    return '';
  }
  return currentCategory;
}

export function inferOutfitGenderFromBusiness(
  business?: { outfitGender?: string | null; businessType?: string | null } | null
): OutfitGender {
  const explicit = String(business?.outfitGender || '').toUpperCase();
  if (explicit === 'MEN' || explicit === 'WOMEN' || explicit === 'UNISEX') {
    return explicit;
  }

  const normalizedType = String(business?.businessType || '').toLowerCase();
  if (normalizedType.includes('women') || normalizedType.includes('female')) {
    return 'WOMEN';
  }
  if (normalizedType.includes('men') || normalizedType.includes('male')) {
    return 'MEN';
  }
  return 'UNISEX';
}
