import { SensorProfile, DeviceInfo } from 'sensor';
import { LiveFilter } from '../dsp/LiveFilter';
import { SpectrumResult } from '../dsp/SpectrumCompute';
import { RingBuffer } from './RingBuffer';

const POWER_STABLE_BAND: number = 4;

export class DeviceUiState {
  mac: string = '';
  profile: SensorProfile | null = null;
  info: DeviceInfo | null = null;
  power: number = -1;
  buffers: Map<number, RingBuffer> = new Map<number, RingBuffer>();
  impedance: Map<number, number> = new Map<number, number>();
  expectedRates: Map<number, number> = new Map<number, number>();
  actualRates: Map<number, number> = new Map<number, number>();
  rateTotalCounts: Map<number, number> = new Map<number, number>();
  rateStreamStartMs: Map<number, number> = new Map<number, number>();
  rateStreamTags: Map<number, number> = new Map<number, number>();
  rateLastDataMs: number = 0;
  lostCounts: Map<number, number> = new Map<number, number>();
  counters: Map<string, number> = new Map<string, number>();
  batches: number = 0;
  totalSamples: number = 0;
  gestureSeen: boolean = false;
  gesture: number = 0;
  rawGesture: number = 0;
  possibility: number = 0;
  strength: number = 0;
  liveFilter: LiveFilter = new LiveFilter();
  flowStarted: boolean = false;
  flowRunning: boolean = false;
  isReplay: boolean = false;
  streaming: boolean = false;
  replayStreamingSeen: boolean = false;
  streamStartTimeSecs: Map<number, number> = new Map<number, number>();
  streamDelayMs: number = 0;
  impedanceEnabled: boolean = false;
  eegPage: number = 0;
  spectra: Map<string, SpectrumResult | null> = new Map<string, SpectrumResult | null>();
  spectraAt: Map<string, number> = new Map<string, number>();
  workletActive: boolean = false;
  dspChannels: Map<number, Float32Array[]> = new Map<number, Float32Array[]>();
  dspSpectra: Map<string, SpectrumResult | null> = new Map<string, SpectrumResult | null>();
  applyPower(power: number): void {
    if (power < 0) {
      return;
    }
    if (this.power < 0 || Math.abs(power - this.power) >= POWER_STABLE_BAND) {
      this.power = power;
    }
  }

  noteRateSamples(type: number, sessionTag: number, valid: number): void {
    const now: number = Date.now();
    if (this.rateStreamTags.get(type) !== sessionTag) {
      this.rateStreamTags.set(type, sessionTag);
      this.rateTotalCounts.set(type, 0);
      this.rateStreamStartMs.set(type, now);
    }
    this.rateTotalCounts.set(type, (this.rateTotalCounts.get(type) ?? 0) + valid);
    this.rateLastDataMs = now;
  }

  updateActualRates(now: number): void {
    if (this.rateLastDataMs > 0 && now - this.rateLastDataMs > 2000) {
      this.actualRates.clear();
      this.rateTotalCounts.clear();
      this.rateStreamStartMs.clear();
      this.rateStreamTags.clear();
      this.rateLastDataMs = 0;
      return;
    }
    this.actualRates.clear();
    this.rateTotalCounts.forEach((total: number, type: number): void => {
      const start: number = this.rateStreamStartMs.get(type) ?? now;
      this.actualRates.set(type, total / Math.max((now - start) / 1000, 0.001));
    });
  }

  resetSession(): void {
    this.buffers.forEach((buf: RingBuffer): void => {
      buf.clear();
    });
    this.impedance.clear();
    this.expectedRates.clear();
    this.actualRates.clear();
    this.rateTotalCounts.clear();
    this.rateStreamStartMs.clear();
    this.rateStreamTags.clear();
    this.rateLastDataMs = 0;
    this.lostCounts.clear();
    this.counters.clear();
    this.batches = 0;
    this.totalSamples = 0;
    this.gestureSeen = false;
    this.power = -1;
    this.flowStarted = false;
    this.streaming = false;
    this.replayStreamingSeen = false;
    this.streamStartTimeSecs.clear();
    this.streamDelayMs = 0;
    this.impedanceEnabled = false;
    this.eegPage = 0;
    this.liveFilter.reset();
    this.spectra.clear();
    this.spectraAt.clear();
    this.workletActive = false;
    this.dspChannels.clear();
    this.dspSpectra.clear();

  }
}
