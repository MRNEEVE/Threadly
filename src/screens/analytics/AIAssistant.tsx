import { 
  Send, 
  Store, 
  User as UserIcon, 
  Loader2, 
  TrendingUp, 
  Package, 
  Shirt, 
  RotateCcw, 
  Copy, 
  Check, 
  Lightbulb,
  ArrowUpRight
} from 'lucide-react';
import { Card, CardContent } from '../../components/ui/Card';
import { useState, useRef, useEffect } from 'react';
import { authFetch } from '../../utils/api';
import clsx from 'clsx';

interface ChatMessage {
  role: 'user' | 'assistant';
  content: string;
}

const BOUTIQUE_SHORTCUTS = [
  {
    icon: TrendingUp,
    title: 'Sales & Revenue Summary',
    desc: 'View recent revenue trends and find out which items are selling fastest.',
    prompt: 'Give me a brief summary of my recent sales and top selling products.',
  },
  {
    icon: Package,
    title: 'Low Stock Check',
    desc: 'Identify suits, kurtas, and fabrics that are running low in inventory.',
    prompt: 'Which products currently have low stock and need to be reordered?',
  },
  {
    icon: Shirt,
    title: 'Product Description',
    desc: 'Generate an attractive customer-ready description for a new clothing item.',
    prompt: 'Write an attractive product description for a premium 3-piece embroidered suit.',
  },
  {
    icon: Lightbulb,
    title: 'Store Advice & Expenses',
    desc: 'Get practical recommendations to manage boutique expenses and grow margins.',
    prompt: 'Give me practical tips to reduce store expenses and improve profit margins.',
  },
];

const SUGGESTION_PILLS = [
  "Today's sales summary",
  "Products low on stock",
  "Suggest items under PKR 5,000",
  "Top selling categories",
  "Tips to increase sales",
];

const INITIAL_WELCOME = "Assalam-o-Alaikum! I'm your Threadly Store Assistant. You can ask me anything about your sales, clothing stock, customer orders, or product descriptions.";

export default function AIAssistant() {
  const [messages, setMessages] = useState<ChatMessage[]>([
    {
      role: 'assistant',
      content: INITIAL_WELCOME,
    },
  ]);
  const [input, setInput] = useState('');
  const [isLoading, setIsLoading] = useState(false);
  const [copiedIndex, setCopiedIndex] = useState<number | null>(null);
  const chatEndRef = useRef<HTMLDivElement>(null);
  const inputRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    chatEndRef.current?.scrollIntoView({ behavior: 'smooth' });
  }, [messages, isLoading]);

  const sendMessage = async (text: string) => {
    const trimmed = text.trim();
    if (!trimmed || isLoading) return;

    const userMessage: ChatMessage = { role: 'user', content: trimmed };
    setMessages((prev) => [...prev, userMessage]);
    setInput('');
    setIsLoading(true);

    try {
      const history = messages
        .filter((_, i) => i > 0)
        .slice(-6)
        .map((m) => ({ role: m.role, content: m.content }));

      const response = await authFetch('/api/ai/chat', {
        method: 'POST',
        body: JSON.stringify({ message: trimmed, history }),
      });

      if (response.ok) {
        const data = await response.json();
        setMessages((prev) => [...prev, { role: 'assistant', content: data.reply }]);
      } else {
        const errorData = await response.json().catch(() => null);
        setMessages((prev) => [
          ...prev,
          { role: 'assistant', content: errorData?.reply || "Sorry, I couldn't process your request. Please try again." },
        ]);
      }
    } catch (error) {
      console.error('Chat error:', error);
      setMessages((prev) => [
        ...prev,
        { role: 'assistant', content: 'Network error. Please make sure the server is running.' },
      ]);
    } finally {
      setIsLoading(false);
    }
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    sendMessage(input);
  };

  const handleCopy = (text: string, index: number) => {
    navigator.clipboard.writeText(text);
    setCopiedIndex(index);
    setTimeout(() => setCopiedIndex(null), 2000);
  };

  const handleResetChat = () => {
    setMessages([
      {
        role: 'assistant',
        content: INITIAL_WELCOME,
      },
    ]);
    setInput('');
  };

  // Clean formatting for headings, bold, and bullet points
  const renderContent = (text: string) => {
    const lines = text.split('\n');
    return lines.map((line, i) => {
      const cleanLine = line.replace(/^(?:###\s+|##\s+|[•\-\*]\s+|\d+\.\s+)/, '');
      const parts = cleanLine.split(/(\*\*.*?\*\*)/g);
      const rendered = parts.map((part, j) => {
        if (part.startsWith('**') && part.endsWith('**')) {
          return <strong key={j} className="font-semibold text-gray-900 dark:text-white">{part.slice(2, -2)}</strong>;
        }
        return <span key={j}>{part}</span>;
      });

      if (line.startsWith('### ') || line.startsWith('## ')) {
        return (
          <h4 key={i} className="font-bold text-gray-900 dark:text-white mt-3 mb-1 text-sm">
            {rendered}
          </h4>
        );
      }
      if (line.startsWith('• ') || line.startsWith('- ') || line.startsWith('* ')) {
        return (
          <div key={i} className="flex gap-2 ml-1.5 my-1 items-start text-gray-700 dark:text-slate-300">
            <span className="text-brand-800 dark:text-brand-400 shrink-0 font-bold">•</span>
            <span className="leading-relaxed">{rendered}</span>
          </div>
        );
      }
      if (/^\d+\.\s/.test(line)) {
        const num = line.match(/^\d+\./)?.[0];
        return (
          <div key={i} className="flex gap-2 ml-1.5 my-1 items-start text-gray-700 dark:text-slate-300">
            <span className="font-semibold text-brand-800 dark:text-brand-400 shrink-0 text-xs">{num}</span>
            <span className="leading-relaxed">{rendered}</span>
          </div>
        );
      }
      if (line.trim() === '---') {
        return <hr key={i} className="my-2.5 border-gray-200 dark:border-slate-800" />;
      }
      if (line.trim() === '') {
        return <div key={i} className="h-1.5" />;
      }

      return <div key={i} className="my-0.5 leading-relaxed text-gray-700 dark:text-slate-300">{rendered}</div>;
    });
  };

  const isInitialState = messages.length <= 1;

  return (
    <div className="space-y-4 flex flex-col h-[calc(100vh-100px)]">
      {/* Clean Header */}
      <div className="flex items-center justify-between gap-3 shrink-0">
        <div>
          <h1 className="text-2xl font-bold text-gray-900 dark:text-white tracking-tight">Store Assistant</h1>
          <p className="text-gray-500 dark:text-slate-400 text-xs sm:text-sm mt-0.5">
            Ask questions about your sales, stock, expenses, and clothing catalog.
          </p>
        </div>

        {!isInitialState && (
          <button
            type="button"
            onClick={handleResetChat}
            className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl text-xs font-medium text-gray-600 dark:text-slate-300 bg-white dark:bg-slate-900 border border-gray-200 dark:border-slate-800 hover:bg-gray-50 dark:hover:bg-slate-800 transition-colors shadow-xs cursor-pointer"
          >
            <RotateCcw className="w-3.5 h-3.5 text-gray-500" />
            New Chat
          </button>
        )}
      </div>

      {/* Main Card */}
      <Card className="flex-1 flex flex-col overflow-hidden border border-gray-200 dark:border-slate-800 shadow-xs rounded-2xl bg-white dark:bg-slate-900">
        <CardContent className="flex-1 p-0 flex flex-col h-full">

          {/* Chat / Content Area */}
          <div className="flex-1 overflow-y-auto p-4 sm:p-6 space-y-5">
            
            {/* INITIAL CLEAN BOUTIQUE STATE */}
            {isInitialState && (
              <div className="max-w-2xl mx-auto py-4 sm:py-6 space-y-6">
                
                {/* Clean, Non-Sci-Fi Boutique Icon & Greeting */}
                <div className="text-center space-y-2">
                  <div className="w-12 h-12 rounded-2xl bg-brand-50 dark:bg-brand-950/60 text-brand-800 dark:text-brand-300 flex items-center justify-center mx-auto border border-brand-100 dark:border-brand-900">
                    <Store className="w-6 h-6" />
                  </div>
                  <h2 className="text-lg sm:text-xl font-bold text-gray-900 dark:text-white">
                    How can I help with your store today?
                  </h2>
                  <p className="text-xs sm:text-sm text-gray-500 dark:text-slate-400 max-w-md mx-auto">
                    Select a topic below to get started, or write your question in the box below.
                  </p>
                </div>

                {/* 4 Clean, Grounded Boutique Shortcut Cards */}
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                  {BOUTIQUE_SHORTCUTS.map((item, idx) => {
                    const Icon = item.icon;
                    return (
                      <button
                        key={idx}
                        type="button"
                        onClick={() => sendMessage(item.prompt)}
                        className="group text-left p-4 rounded-xl border border-gray-200 dark:border-slate-800 bg-gray-50/60 dark:bg-slate-800/40 hover:bg-white dark:hover:bg-slate-800 hover:border-brand-800/40 dark:hover:border-brand-500/40 hover:shadow-xs transition-all cursor-pointer flex flex-col justify-between"
                      >
                        <div className="flex items-center justify-between mb-2">
                          <div className="w-8 h-8 rounded-lg bg-white dark:bg-slate-700 text-brand-800 dark:text-brand-300 flex items-center justify-center border border-gray-200/80 dark:border-slate-600 shadow-2xs">
                            <Icon className="w-4 h-4" />
                          </div>
                          <ArrowUpRight className="w-4 h-4 text-gray-400 group-hover:text-brand-800 dark:group-hover:text-brand-400 transition-colors" />
                        </div>
                        <h3 className="font-semibold text-sm text-gray-900 dark:text-white group-hover:text-brand-800 dark:group-hover:text-brand-400 transition-colors">
                          {item.title}
                        </h3>
                        <p className="text-xs text-gray-500 dark:text-slate-400 mt-1 leading-relaxed">
                          {item.desc}
                        </p>
                      </button>
                    );
                  })}
                </div>

              </div>
            )}

            {/* CHAT MESSAGES STREAM */}
            {!isInitialState && (
              <div className="max-w-3xl mx-auto space-y-4">
                {messages.map((msg, index) => {
                  const isAssistant = msg.role === 'assistant';
                  return (
                    <div
                      key={index}
                      className={clsx(
                        "flex gap-3",
                        isAssistant ? "justify-start max-w-[90%] sm:max-w-[85%]" : "justify-end max-w-[90%] sm:max-w-[85%] ml-auto"
                      )}
                    >
                      {isAssistant && (
                        <div className="w-8 h-8 rounded-full bg-brand-50 text-brand-800 dark:bg-brand-950/60 dark:text-brand-300 flex items-center justify-center shrink-0 border border-brand-200 dark:border-brand-900 mt-0.5">
                          <Store className="w-4 h-4" />
                        </div>
                      )}

                      <div className="flex flex-col gap-1 flex-1 min-w-0">
                        <div
                          className={clsx(
                            "p-3.5 sm:p-4 rounded-2xl text-sm leading-relaxed",
                            isAssistant
                              ? "bg-gray-50 dark:bg-slate-800 border border-gray-200/80 dark:border-slate-700 text-gray-800 dark:text-slate-200 rounded-tl-xs"
                              : "bg-brand-800 text-white rounded-tr-xs ml-auto font-medium"
                          )}
                        >
                          {isAssistant ? renderContent(msg.content) : msg.content}
                        </div>

                        {isAssistant && (
                          <div className="flex items-center gap-2 px-1">
                            <button
                              type="button"
                              onClick={() => handleCopy(msg.content, index)}
                              className="text-[11px] text-gray-400 hover:text-gray-700 dark:hover:text-white flex items-center gap-1 transition-colors cursor-pointer"
                            >
                              {copiedIndex === index ? (
                                <>
                                  <Check className="w-3 h-3 text-emerald-600" />
                                  <span className="text-emerald-600">Copied</span>
                                </>
                              ) : (
                                <>
                                  <Copy className="w-3 h-3" />
                                  <span>Copy</span>
                                </>
                              )}
                            </button>
                          </div>
                        )}
                      </div>

                      {!isAssistant && (
                        <div className="w-8 h-8 rounded-full bg-gray-100 dark:bg-slate-800 text-gray-600 dark:text-slate-300 flex items-center justify-center shrink-0 border border-gray-200 dark:border-slate-700 mt-0.5">
                          <UserIcon className="w-4 h-4" />
                        </div>
                      )}
                    </div>
                  );
                })}

                {isLoading && (
                  <div className="flex gap-3 max-w-[85%]">
                    <div className="w-8 h-8 rounded-full bg-brand-50 text-brand-800 dark:bg-brand-950/60 dark:text-brand-300 flex items-center justify-center shrink-0 border border-brand-200 dark:border-brand-900">
                      <Store className="w-4 h-4" />
                    </div>
                    <div className="bg-gray-50 dark:bg-slate-800 px-4 py-3 rounded-2xl border border-gray-200/80 dark:border-slate-700 text-xs text-gray-500 dark:text-slate-400 flex items-center gap-2">
                      <Loader2 className="w-3.5 h-3.5 animate-spin text-brand-800 dark:text-brand-400" />
                      Checking store data...
                    </div>
                  </div>
                )}

                <div ref={chatEndRef} />
              </div>
            )}
          </div>

          {/* Bottom Input Area */}
          <div className="p-3 sm:p-4 bg-white dark:bg-slate-900 border-t border-gray-100 dark:border-slate-800 shrink-0">
            <div className="max-w-2xl mx-auto space-y-2.5">
              {/* Subtle Suggestion Pills */}
              <div className="flex items-center gap-1.5 overflow-x-auto no-scrollbar py-0.5">
                {SUGGESTION_PILLS.map((pill, index) => (
                  <button
                    key={index}
                    type="button"
                    onClick={() => sendMessage(pill)}
                    disabled={isLoading}
                    className="px-2.5 py-1 bg-gray-50 dark:bg-slate-800 border border-gray-200 dark:border-slate-700 rounded-lg text-xs text-gray-600 dark:text-slate-300 hover:bg-gray-100 dark:hover:bg-slate-700 hover:text-gray-900 dark:hover:text-white transition-all shrink-0 cursor-pointer disabled:opacity-50"
                  >
                    {pill}
                  </button>
                ))}
              </div>

              {/* Standard Input Form */}
              <form onSubmit={handleSubmit} className="relative flex items-center">
                <input
                  ref={inputRef}
                  type="text"
                  value={input}
                  onChange={(e) => setInput(e.target.value)}
                  disabled={isLoading}
                  className="w-full pl-4 pr-12 py-3 bg-gray-50 dark:bg-slate-800/90 border border-gray-200 dark:border-slate-700 rounded-xl text-xs sm:text-sm text-gray-900 dark:text-white focus:outline-none focus:ring-2 focus:ring-brand-500/20 focus:border-brand-800 dark:focus:border-brand-400 focus:bg-white dark:focus:bg-slate-800 transition-all placeholder-gray-400 dark:placeholder-slate-500 disabled:opacity-50"
                  placeholder="Ask a question about your products, sales, or inventory..."
                />
                <button
                  type="submit"
                  disabled={isLoading || !input.trim()}
                  className="absolute right-2 w-8 h-8 bg-brand-800 hover:bg-brand-900 rounded-lg flex items-center justify-center text-white transition-colors disabled:opacity-30 disabled:cursor-not-allowed cursor-pointer"
                  title="Send"
                >
                  <Send className="w-3.5 h-3.5" />
                </button>
              </form>
            </div>
          </div>

        </CardContent>
      </Card>
    </div>
  );
}
