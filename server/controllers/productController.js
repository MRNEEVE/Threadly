import Product from '../models/Product.js';
import { checkProductAnomalies } from '../services/anomalyService.js';

const MAX_PRODUCT_IMAGES = 20;
const LEGACY_PLACEHOLDER_FRAGMENT = '1595777457583';

function sanitizeImageEntry(val) {
  if (typeof val !== 'string') return '';
  const trimmed = val.trim();
  if (!trimmed || trimmed.includes(LEGACY_PLACEHOLDER_FRAGMENT)) return '';
  return trimmed;
}

export function normalizeProductImagesInput({ images, image }) {
  if (Array.isArray(images)) {
    const cleaned = images.map(sanitizeImageEntry).filter(Boolean);
    return {
      provided: true,
      exceedsLimit: cleaned.length > MAX_PRODUCT_IMAGES,
      images: cleaned,
      coverImage: cleaned[0] || '',
    };
  }
  if (image !== undefined) {
    const single = sanitizeImageEntry(image);
    const cleaned = single ? [single] : [];
    return {
      provided: true,
      exceedsLimit: false,
      images: cleaned,
      coverImage: single,
    };
  }
  return {
    provided: false,
    exceedsLimit: false,
    images: [],
    coverImage: '',
  };
}

export function serializeProductWithGallery(productDoc) {
  const obj = typeof productDoc?.toObject === 'function' ? productDoc.toObject() : { ...productDoc };
  const rawList = Array.isArray(obj.images) ? obj.images.map(sanitizeImageEntry).filter(Boolean) : [];
  const rawSingle = sanitizeImageEntry(obj.image);
  const resolvedImages = rawList.length > 0 ? rawList.slice(0, MAX_PRODUCT_IMAGES) : (rawSingle ? [rawSingle] : []);
  return {
    ...obj,
    images: resolvedImages,
    image: resolvedImages[0] || '',
  };
}

// @desc    Get all products
// @route   GET /api/products
// @access  Private
export const getProducts = async (req, res) => {
  try {
    const products = await Product.find({ user: req.user._id });
    res.json(products.map(serializeProductWithGallery));
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// @desc    Get product by ID
// @route   GET /api/products/:id
// @access  Private
export const getProductById = async (req, res) => {
  try {
    const product = await Product.findById(req.params.id);
    if (product && product.user.toString() === req.user._id.toString()) {
      res.json(serializeProductWithGallery(product));
    } else {
      res.status(404);
      throw new Error('Product not found');
    }
  } catch (error) {
    res.status(404).json({ message: 'Product not found' });
  }
};

// @desc    Create a product
// @route   POST /api/products
// @access  Private
export const createProduct = async (req, res) => {
  try {
    const { productId, name, category, price, costPrice, stock, image, images, variants } = req.body;

    const normalizedGallery = normalizeProductImagesInput({ images, image });
    if (normalizedGallery.exceedsLimit) {
      return res.status(400).json({ message: `Maximum ${MAX_PRODUCT_IMAGES} photos allowed per product.` });
    }

    const finalProductId = (productId && typeof productId === 'string' && productId.trim())
      ? productId.trim()
      : `PRD-${Math.floor(1000 + Math.random() * 9000)}`;

    const existingProduct = await Product.findOne({ user: req.user._id, productId: finalProductId });
    if (existingProduct) {
      return res.status(400).json({ message: `Product ID "${finalProductId}" already exists. Please choose a unique ID.` });
    }

    const product = new Product({
      user: req.user._id,
      productId: finalProductId,
      name,
      category,
      price,
      costPrice,
      stock,
      image: normalizedGallery.coverImage,
      images: normalizedGallery.images,
      variants
    });

    const createdProduct = await product.save();
    const { warning, warnings } = await checkProductAnomalies({
      userId: req.user._id,
      name,
      category,
      productId: finalProductId,
      price,
      costPrice,
      stock,
      createdProductId: createdProduct._id,
    });

    const payload = serializeProductWithGallery(createdProduct);
    if (warning) {
      payload.warning = warning;
      payload.warnings = warnings;
    }

    res.status(201).json(payload);
  } catch (error) {
    if (error.code === 11000) {
      return res.status(400).json({ message: 'Product ID already exists. Please choose a unique ID.' });
    }
    res.status(400).json({ message: error.message });
  }
};

// @desc    Update a product
// @route   PUT /api/products/:id
// @access  Private
export const updateProduct = async (req, res) => {
  try {
    const { productId, name, category, price, costPrice, stock, image, images, variants } = req.body;

    const product = await Product.findById(req.params.id);

    if (product && product.user.toString() === req.user._id.toString()) {
      const normalizedGallery = normalizeProductImagesInput({ images, image });
      if (normalizedGallery.exceedsLimit) {
        return res.status(400).json({ message: `Maximum ${MAX_PRODUCT_IMAGES} photos allowed per product.` });
      }

      if (productId && typeof productId === 'string' && productId.trim() && productId.trim() !== product.productId) {
        const existing = await Product.findOne({
          user: req.user._id,
          productId: productId.trim(),
          _id: { $ne: product._id }
        });
        if (existing) {
          return res.status(400).json({ message: `Product ID "${productId.trim()}" is already in use by another product.` });
        }
        product.productId = productId.trim();
      }

      product.name = name || product.name;
      product.category = category || product.category;
      product.price = price !== undefined ? price : product.price;
      product.costPrice = costPrice !== undefined ? costPrice : product.costPrice;
      product.stock = stock !== undefined ? stock : product.stock;
      if (normalizedGallery.provided) {
        product.images = normalizedGallery.images;
        product.image = normalizedGallery.coverImage;
      }
      product.variants = variants || product.variants;

      const updatedProduct = await product.save();
      res.json(serializeProductWithGallery(updatedProduct));
    } else {
      res.status(404);
      throw new Error('Product not found');
    }
  } catch (error) {
    if (error.code === 11000) {
      return res.status(400).json({ message: 'Product ID already exists. Please choose a unique ID.' });
    }
    res.status(400).json({ message: error.message });
  }
};

// @desc    Delete a product
// @route   DELETE /api/products/:id
// @access  Private
export const deleteProduct = async (req, res) => {
  try {
    const product = await Product.findById(req.params.id);
    
    if (product && product.user.toString() === req.user._id.toString()) {
      await Product.deleteOne({ _id: product._id });
      res.json({ message: 'Product removed' });
    } else {
      res.status(404);
      throw new Error('Product not found');
    }
  } catch (error) {
    res.status(400).json({ message: error.message });
  }
};
