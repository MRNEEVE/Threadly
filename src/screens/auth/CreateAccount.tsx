import { Link, useNavigate } from 'react-router-dom';
import { User, Mail, Lock, Tag, Shirt } from 'lucide-react';
import { useState } from 'react';
import clsx from 'clsx';
import Logo from '../../components/ui/Logo';
import { Button } from '../../components/ui/Button';
import { useAuth } from '../../context/AuthContext';
import {
  OUTFIT_GENDER_OPTIONS,
  getCategoriesForOutfitGender,
  resolveCategoryForGenderSwitch,
  type OutfitGender,
} from '../../constants/categories';

export default function CreateAccount() {
  const navigate = useNavigate();
  const { register } = useAuth();
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [outfitGender, setOutfitGender] = useState<OutfitGender | ''>('');
  const [selectedCategory, setSelectedCategory] = useState('');
  const [error, setError] = useState('');
  const [isLoading, setIsLoading] = useState(false);

  const availableCategories = getCategoriesForOutfitGender(outfitGender);

  const handleGenderChange = (nextGender: OutfitGender) => {
    setSelectedCategory((prevCategory) =>
      resolveCategoryForGenderSwitch(outfitGender, nextGender, prevCategory)
    );
    setOutfitGender(nextGender);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');

    if (!name || !email || !password) {
      setError('Please fill in all fields');
      return;
    }

    if (password.length < 6) {
      setError('Password must be at least 6 characters');
      return;
    }

    if (!outfitGender) {
      setError('Please select an outfit type');
      return;
    }

    if (!selectedCategory || !availableCategories.includes(selectedCategory)) {
      setError('Please select a valid store category for the chosen outfit type');
      return;
    }

    setIsLoading(true);
    const result = await register(name, email, password);
    setIsLoading(false);

    if (result.success) {
      try {
        localStorage.setItem(
          'threadly_registration_outfit',
          JSON.stringify({ outfitGender, selectedCategory })
        );
      } catch {
        // ignore storage errors
      }
      navigate('/setup', {
        state: { outfitGender, selectedCategory },
      });
    } else {
      setError(result.message || 'Registration failed');
    }
  };

  return (
    <div className="w-full min-h-screen bg-gray-50 flex flex-col items-center justify-center p-6 relative overflow-hidden">
      {/* Decorative background elements */}
      <div className="absolute top-0 left-0 w-full h-full overflow-hidden z-0 pointer-events-none">
        <div className="absolute -top-[20%] -left-[10%] w-[40%] h-[40%] rounded-full bg-brand-100 blur-3xl opacity-50"></div>
        <div className="absolute top-[60%] -right-[10%] w-[40%] h-[40%] rounded-full bg-brand-100 blur-3xl opacity-50"></div>
      </div>

      <div className="w-full max-w-md z-10">
        <div className="bg-white p-8 rounded-3xl shadow-xl border border-gray-100">
          <div className="flex flex-col items-center mb-8">
            <div className="bg-brand-50 p-4 rounded-2xl mb-4 text-brand-800">
              <Logo className="w-10 h-10" />
            </div>
            <h1 className="text-2xl font-bold text-gray-900 tracking-tight">Create Account</h1>
            <p className="text-gray-500 text-sm mt-1">Start managing your clothing business.</p>
          </div>

          {error && (
            <div className="mb-4 p-3 bg-red-50 border border-red-200 rounded-xl text-sm text-red-600">
              {error}
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Full Name</label>
              <div className="relative">
                <div className="absolute inset-y-0 left-0 pl-4 flex items-center pointer-events-none">
                  <User className="h-5 w-5 text-gray-400" />
                </div>
                <input
                  type="text"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  className="block w-full pl-11 pr-4 py-3 bg-gray-50 border border-gray-200 rounded-xl text-sm text-gray-900 placeholder-gray-400 focus:bg-white focus:border-brand-500 focus:ring-2 focus:ring-brand-500/20 transition-all"
                  placeholder="Ali Khan"
                />
              </div>
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Email address</label>
              <div className="relative">
                <div className="absolute inset-y-0 left-0 pl-4 flex items-center pointer-events-none">
                  <Mail className="h-5 w-5 text-gray-400" />
                </div>
                <input
                  type="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  className="block w-full pl-11 pr-4 py-3 bg-gray-50 border border-gray-200 rounded-xl text-sm text-gray-900 placeholder-gray-400 focus:bg-white focus:border-brand-500 focus:ring-2 focus:ring-brand-500/20 transition-all"
                  placeholder="name@example.com"
                />
              </div>
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Password</label>
              <div className="relative">
                <div className="absolute inset-y-0 left-0 pl-4 flex items-center pointer-events-none">
                  <Lock className="h-5 w-5 text-gray-400" />
                </div>
                <input
                  type="password"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  className="block w-full pl-11 pr-4 py-3 bg-gray-50 border border-gray-200 rounded-xl text-sm text-gray-900 placeholder-gray-400 focus:bg-white focus:border-brand-500 focus:ring-2 focus:ring-brand-500/20 transition-all"
                  placeholder="••••••••"
                />
              </div>
            </div>

            {/* Outfit Gender / Type Selector */}
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1.5">
                <span className="inline-flex items-center gap-1.5">
                  <Shirt className="h-4 w-4 text-gray-400" />
                  Outfit Type
                </span>
              </label>
              <div className="grid grid-cols-2 sm:grid-cols-4 gap-2" role="radiogroup" aria-label="Outfit Type">
                {OUTFIT_GENDER_OPTIONS.map((option) => {
                  const isSelected = outfitGender === option.value;
                  return (
                    <button
                      key={option.value}
                      type="button"
                      role="radio"
                      aria-checked={isSelected}
                      onClick={() => handleGenderChange(option.value)}
                      className={clsx(
                        'px-2.5 py-2.5 rounded-xl border text-xs font-semibold transition-all cursor-pointer text-center',
                        isSelected
                          ? 'bg-brand-800 text-white border-brand-800 shadow-xs'
                          : 'bg-gray-50 text-gray-700 border-gray-200 hover:bg-gray-100'
                      )}
                    >
                      {option.label}
                    </button>
                  );
                })}
              </div>
            </div>

            {/* Dynamic Clothing Category Dropdown */}
            <div>
              <label htmlFor="registration-category" className="block text-sm font-medium text-gray-700 mb-1">
                Primary Store Category
              </label>
              <div className="relative">
                <div className="absolute inset-y-0 left-0 pl-4 flex items-center pointer-events-none">
                  <Tag className="h-5 w-5 text-gray-400" />
                </div>
                <select
                  id="registration-category"
                  value={selectedCategory}
                  onChange={(e) => setSelectedCategory(e.target.value)}
                  disabled={!outfitGender}
                  className={clsx(
                    'block w-full pl-11 pr-4 py-3 bg-gray-50 border border-gray-200 rounded-xl text-sm text-gray-900 focus:bg-white focus:border-brand-500 focus:ring-2 focus:ring-brand-500/20 transition-all',
                    !outfitGender && 'opacity-60 cursor-not-allowed'
                  )}
                >
                  <option value="">
                    {outfitGender ? 'Select a category...' : 'Select an outfit type first'}
                  </option>
                  {availableCategories.map((cat) => (
                    <option key={cat} value={cat}>
                      {cat}
                    </option>
                  ))}
                </select>
              </div>
            </div>

            <Button type="submit" variant="primary" className="w-full py-3.5 text-base mt-6" disabled={isLoading}>
              {isLoading ? 'Creating Account...' : 'Create Account'}
            </Button>
          </form>

          <p className="text-center text-sm text-gray-600 mt-8">
            Already have an account?{' '}
            <Link to="/login" className="font-bold text-brand-800 hover:text-brand-900 transition-colors">
              Sign In
            </Link>
          </p>
        </div>

        <div className="mt-6 flex flex-wrap items-center justify-center gap-3 sm:gap-4 text-xs text-gray-500">
          <Link to="/terms" className="hover:text-brand-800 hover:underline transition-colors">
            Terms &amp; Conditions
          </Link>
          <span aria-hidden="true">•</span>
          <Link to="/privacy" className="hover:text-brand-800 hover:underline transition-colors">
            Privacy Policy
          </Link>
          <span aria-hidden="true">•</span>
          <Link to="/refund" className="hover:text-brand-800 hover:underline transition-colors">
            Refund Policy
          </Link>
        </div>
      </div>
    </div>
  );
}
