import Business from '../models/Business.js';
import { validateOptionalPakistaniPhone } from '../utils/phoneValidation.js';

const VALID_OUTFIT_GENDERS = new Set(['MEN', 'WOMEN', 'UNISEX', 'KIDS']);

function resolveOutfitGender(explicitGender, businessType) {
  if (explicitGender && VALID_OUTFIT_GENDERS.has(String(explicitGender).toUpperCase())) {
    return String(explicitGender).toUpperCase();
  }
  const normalized = String(businessType || '').toLowerCase();
  if (normalized.includes('kid') || normalized.includes('child')) {
    return 'KIDS';
  }
  if (normalized.includes('women') || normalized.includes('female')) {
    return 'WOMEN';
  }
  if (normalized.includes('men') || normalized.includes('male')) {
    return 'MEN';
  }
  return 'UNISEX';
}

// @desc    Get business profile
// @route   GET /api/business
// @access  Private
export const getBusiness = async (req, res) => {
  try {
    const business = await Business.findOne({ user: req.user._id });
    if (business) {
      const obj = business.toObject();
      if (!obj.outfitGender) {
        obj.outfitGender = resolveOutfitGender(null, obj.businessType);
      }
      res.json(obj);
    } else {
      res.json({
        businessName: '',
        businessType: 'Retail Clothing',
        outfitGender: 'UNISEX',
        city: '',
        currency: 'PKR',
        address: '',
        phone: '',
        taxNumber: ''
      });
    }
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// @desc    Create business profile
// @route   POST /api/business
// @access  Private
export const createBusiness = async (req, res) => {
  try {
    const { businessName, businessType, outfitGender, city, currency, address, phone, taxNumber } = req.body;
    const trimmedPhone = phone !== undefined ? String(phone).trim() : undefined;
    if (trimmedPhone !== undefined) {
      const phoneError = validateOptionalPakistaniPhone(trimmedPhone);
      if (phoneError) {
        return res.status(400).json({ message: phoneError });
      }
    }
    const resolvedGender = resolveOutfitGender(outfitGender, businessType);

    let business = await Business.findOne({ user: req.user._id });
    if (business) {
      business.businessName = businessName || business.businessName;
      business.businessType = businessType || business.businessType;
      business.outfitGender = outfitGender ? resolvedGender : (business.outfitGender || resolvedGender);
      business.city = city || business.city;
      business.currency = currency || business.currency;
      business.address = address !== undefined ? address : business.address;
      business.phone = trimmedPhone !== undefined ? trimmedPhone : business.phone;
      business.taxNumber = taxNumber !== undefined ? taxNumber : business.taxNumber;
      await business.save();
      return res.json(business);
    }

    business = await Business.create({
      user: req.user._id,
      businessName: businessName || 'My Business',
      businessType: businessType || 'Retail Clothing',
      outfitGender: resolvedGender,
      city: city || 'Karachi',
      currency: currency || 'PKR',
      address: address || '',
      phone: trimmedPhone || '',
      taxNumber: taxNumber || '',
    });

    res.status(201).json(business);
  } catch (error) {
    res.status(400).json({ message: error.message });
  }
};

// @desc    Update business profile
// @route   PUT /api/business
// @access  Private
export const updateBusiness = async (req, res) => {
  try {
    const trimmedPhone = req.body.phone !== undefined ? String(req.body.phone).trim() : undefined;
    if (trimmedPhone !== undefined) {
      const phoneError = validateOptionalPakistaniPhone(trimmedPhone);
      if (phoneError) {
        return res.status(400).json({ message: phoneError });
      }
    }

    let business = await Business.findOne({ user: req.user._id });

    if (business) {
      if (req.body.businessName !== undefined) business.businessName = req.body.businessName;
      if (req.body.businessType !== undefined) business.businessType = req.body.businessType;
      if (req.body.outfitGender !== undefined) {
        business.outfitGender = resolveOutfitGender(req.body.outfitGender, req.body.businessType ?? business.businessType);
      }
      if (req.body.city !== undefined) business.city = req.body.city;
      if (req.body.currency !== undefined) business.currency = req.body.currency;
      if (req.body.address !== undefined) business.address = req.body.address;
      if (trimmedPhone !== undefined) business.phone = trimmedPhone;
      if (req.body.taxNumber !== undefined) business.taxNumber = req.body.taxNumber;

      const updatedBusiness = await business.save();
      return res.json(updatedBusiness);
    } else {
      business = await Business.create({
        user: req.user._id,
        businessName: req.body.businessName || 'My Business',
        businessType: req.body.businessType || 'Retail Clothing',
        outfitGender: resolveOutfitGender(req.body.outfitGender, req.body.businessType),
        city: req.body.city || 'Karachi',
        currency: req.body.currency || 'PKR',
        address: req.body.address || '',
        phone: trimmedPhone || '',
        taxNumber: req.body.taxNumber || '',
      });
      return res.json(business);
    }
  } catch (error) {
    res.status(400).json({ message: error.message });
  }
};
