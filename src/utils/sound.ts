/**
 * Modern, descent notification chime audio synthesizer using the Web Audio API.
 * Produces a warm, elegant 2-tone / 3-tone chime (similar to macOS / Slack) without
 * needing any external audio assets or network downloads.
 */

const STORAGE_KEY = 'threadly_notification_sound';

let audioCtx: AudioContext | null = null;

function getAudioContext(): AudioContext | null {
  try {
    if (!audioCtx) {
      const AudioContextClass = window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
      if (AudioContextClass) {
        audioCtx = new AudioContextClass();
      }
    }
    if (audioCtx && audioCtx.state === 'suspended') {
      audioCtx.resume().catch(() => {
        // autoplay restriction before first user gesture
      });
    }
    return audioCtx;
  } catch {
    return null;
  }
}

/**
 * Check if notification sound is enabled in user settings (default: true)
 */
export function isSoundEnabled(): boolean {
  try {
    return localStorage.getItem(STORAGE_KEY) !== 'false';
  } catch {
    return true;
  }
}

/**
 * Enable or disable notification sounds
 */
export function setSoundEnabled(enabled: boolean): void {
  try {
    localStorage.setItem(STORAGE_KEY, enabled ? 'true' : 'false');
    window.dispatchEvent(new CustomEvent('sound:setting-changed', { detail: { enabled } }));
  } catch {
    // ignore local storage errors
  }
}

/**
 * Play a descent, elegant notification alert chime
 * @param force - If true, plays regardless of user preference (e.g. for preview / test button)
 */
export function playNotificationSound(force = false): void {
  if (!force && !isSoundEnabled()) {
    return;
  }

  const ctx = getAudioContext();
  if (!ctx) return;

  try {
    const now = ctx.currentTime;

    // Master volume gain node to keep the sound subtle and pleasant
    const masterGain = ctx.createGain();
    masterGain.gain.setValueAtTime(0.25, now);
    masterGain.connect(ctx.destination);

    // Filter to soften harmonics and create a warm, gentle bell timbre
    const filter = ctx.createBiquadFilter();
    filter.type = 'lowpass';
    filter.frequency.setValueAtTime(3200, now);
    filter.connect(masterGain);

    // Chime notes: F#5 (739.99 Hz) -> A#5 (932.33 Hz) -> C#6 (1108.73 Hz)
    // A lush, modern major-triad chime that sounds professional and soothing
    const notes = [
      { freq: 739.99, delay: 0.00, duration: 0.28 },
      { freq: 932.33, delay: 0.08, duration: 0.35 },
      { freq: 1108.73, delay: 0.16, duration: 0.65 },
    ];

    notes.forEach(({ freq, delay, duration }) => {
      const startTime = now + delay;
      const endTime = startTime + duration;

      const osc = ctx.createOscillator();
      const gain = ctx.createGain();

      osc.type = 'sine';
      osc.frequency.setValueAtTime(freq, startTime);

      // Smooth attack to avoid clicking, followed by natural exponential decay
      gain.gain.setValueAtTime(0.0001, startTime);
      gain.gain.exponentialRampToValueAtTime(0.7, startTime + 0.015);
      gain.gain.exponentialRampToValueAtTime(0.0001, endTime);

      osc.connect(gain);
      gain.connect(filter);

      osc.start(startTime);
      osc.stop(endTime);
    });
  } catch (err) {
    console.debug('[Audio] Could not play notification chime:', err);
  }
}

