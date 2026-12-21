let sound;

function createSound() {
  const context = new AudioContext();
  const output = context.createGain();
  output.gain.value = 0;
  output.connect(context.destination);
  const motor = context.createOscillator();
  motor.type = "sawtooth";
  motor.frequency.value = 62;
  const filter = context.createBiquadFilter();
  filter.type = "lowpass";
  filter.frequency.value = 240;
  motor.connect(filter).connect(output);
  motor.start();
  const head = createNoise(context, 1);
  const band = context.createBiquadFilter();
  band.type = "bandpass";
  band.frequency.value = 2600;
  const strokes = context.createGain();
  strokes.gain.value = 0;
  const rhythm = context.createOscillator();
  rhythm.type = "square";
  rhythm.frequency.value = 3;
  const depth = context.createGain();
  depth.gain.value = 0.25;
  rhythm.connect(depth).connect(strokes.gain);
  head.loop = true;
  head.connect(band).connect(strokes).connect(output);
  rhythm.start();
  head.start();
  return { context, output, motor, rhythm };
}

function createNoise(context, seconds) {
  const buffer = context.createBuffer(1, context.sampleRate * seconds, context.sampleRate);
  const samples = buffer.getChannelData(0);
  for (let index = 0; index < samples.length; index += 1) {
    samples[index] = Math.random() * 2 - 1;
  }
  const source = context.createBufferSource();
  source.buffer = buffer;
  return source;
}

function playSound({ volume, stage }) {
  sound ??= createSound();
  const now = sound.context.currentTime;
  const isStrained = stage === "critical";
  sound.output.gain.setTargetAtTime(volume * 0.25, now, 0.1);
  sound.motor.frequency.setTargetAtTime(isStrained ? 96 : 62, now, 0.4);
  sound.rhythm.frequency.setTargetAtTime(isStrained ? 6 : 3, now, 0.4);
}

function playExplosion() {
  sound ??= createSound();
  const { context } = sound;
  const blast = createNoise(context, 1.5);
  const filter = context.createBiquadFilter();
  filter.type = "lowpass";
  filter.frequency.setValueAtTime(900, context.currentTime);
  filter.frequency.exponentialRampToValueAtTime(50, context.currentTime + 1.4);
  const fade = context.createGain();
  fade.gain.setValueAtTime(0.6, context.currentTime);
  fade.gain.exponentialRampToValueAtTime(0.001, context.currentTime + 1.4);
  blast.connect(filter).connect(fade).connect(context.destination);
  blast.start();
}
