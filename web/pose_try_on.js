(() => {
  const poseUrl =
    'https://cdn.jsdelivr.net/npm/@mediapipe/pose@0.5.1675469404/pose.js';
  let poseScript;

  function loadPose() {
    if (window.Pose) return Promise.resolve(window.Pose);
    if (poseScript) return poseScript;
    poseScript = new Promise((resolve, reject) => {
      const script = document.createElement('script');
      script.src = poseUrl;
      script.async = true;
      script.onload = () => resolve(window.Pose);
      script.onerror = () => reject(new Error('Gagal memuat model pelacakan tubuh.'));
      document.head.appendChild(script);
    });
    return poseScript;
  }

  function projectToPreview(point, video, width, height) {
    const scale = Math.max(
      width / video.videoWidth,
      height / video.videoHeight,
    );
    const cropX = (video.videoWidth * scale - width) / 2;
    const cropY = (video.videoHeight * scale - height) / 2;
    const x = point.x * video.videoWidth * scale - cropX;
    const y = point.y * video.videoHeight * scale - cropY;
    return { x: width - x, y, visibility: point.visibility ?? 1 };
  }

  function smoothPoints(previous, next) {
    if (!previous) return next;
    const factor = 0.35;
    return next.map((point, index) => ({
      x: previous[index].x + (point.x - previous[index].x) * factor,
      y: previous[index].y + (point.y - previous[index].y) * factor,
      visibility: point.visibility,
    }));
  }

  function drawGarment(
    canvas,
    garment,
    garmentCategory,
    landmarks,
    video,
    width,
    height,
    previousPoints,
  ) {
    const context = canvas.getContext('2d');
    context.clearRect(0, 0, width, height);
    if (
      video.videoWidth <= 0 ||
      video.videoHeight <= 0 ||
      !landmarks ||
      landmarks.length < 25
    ) {
      return { tracked: false, smoothedPoints: null };
    }

    const leftShoulder = landmarks[11];
    const rightShoulder = landmarks[12];
    const isValidPoint = (point, minVis = 0.45) =>
      Boolean(
        point &&
          (point.visibility ?? 1) >= minVis &&
          Number.isFinite(point.x) &&
          Number.isFinite(point.y) &&
          point.x >= 0 &&
          point.x <= 1 &&
          point.y >= 0 &&
          point.y <= 1,
      );

    if (!isValidPoint(leftShoulder) || !isValidPoint(rightShoulder)) {
      return { tracked: false, smoothedPoints: null };
    }

    const normalizedShoulderWidth = Math.abs(
      rightShoulder.x - leftShoulder.x,
    );
    const normalizedShoulderY = (leftShoulder.y + rightShoulder.y) / 2;
    const rawLeftHip = landmarks[23];
    const rawRightHip = landmarks[24];
    const leftHip = isValidPoint(rawLeftHip, 0.35)
      ? rawLeftHip
      : {
          x: leftShoulder.x + (rightShoulder.x - leftShoulder.x) * 0.08,
          y: Math.min(
            1.15,
            normalizedShoulderY + Math.max(0.32, normalizedShoulderWidth * 1.35),
          ),
          visibility: 0.8,
        };
    const rightHip = isValidPoint(rawRightHip, 0.35)
      ? rawRightHip
      : {
          x: rightShoulder.x - (rightShoulder.x - leftShoulder.x) * 0.08,
          y: Math.min(
            1.15,
            normalizedShoulderY + Math.max(0.32, normalizedShoulderWidth * 1.35),
          ),
          visibility: 0.8,
        };

    const sourcePoints = [leftShoulder, rightShoulder, leftHip, rightHip];

    const smoothedPoints = smoothPoints(previousPoints, sourcePoints);
    const projectedPoints = smoothedPoints.map((point) =>
      projectToPreview(point, video, width, height),
    );
    if (
      projectedPoints.some(
        (point) =>
          point.x < 0 ||
          point.x > width ||
          point.y < 0 ||
          point.y > height,
      )
    ) {
      return { tracked: false, smoothedPoints: null };
    }
    const [shoulderA, shoulderB, hipA, hipB] = projectedPoints;
    const [shoulderLeft, shoulderRight] =
      shoulderA.x < shoulderB.x ? [shoulderA, shoulderB] : [shoulderB, shoulderA];
    const [hipLeft, hipRight] =
      hipA.x < hipB.x ? [hipA, hipB] : [hipB, hipA];
    const shoulderWidth = shoulderRight.x - shoulderLeft.x;
    const shoulderY = (shoulderLeft.y + shoulderRight.y) / 2;
    const hipY = (hipLeft.y + hipRight.y) / 2;
    const torsoHeight = hipY - shoulderY;
    const hipWidth = hipRight.x - hipLeft.x;
    if (
      shoulderWidth < width * 0.1 ||
      torsoHeight < height * 0.12 ||
      hipWidth <= 0
    ) {
      return { tracked: false, smoothedPoints: null };
    }

    if (garment) {
      const garmentWidth = Math.max(shoulderWidth * 1.36, hipWidth * 1.08);
      const centerX =
        (shoulderLeft.x +
          shoulderRight.x +
          hipLeft.x +
          hipRight.x) /
        4;
      const top = shoulderY - shoulderWidth * 0.08;
      const bottom = hipY + torsoHeight * 0.08;
      context.globalAlpha = 0.94;
      context.drawImage(
        garment,
        centerX - garmentWidth / 2,
        top,
        garmentWidth,
        bottom - top,
      );
      context.globalAlpha = 1;
    }
    return { tracked: true, smoothedPoints };
  }

  function trimTransparentBackground(source) {
    const context = source.getContext('2d');
    const pixels = context.getImageData(0, 0, source.width, source.height);
    let left = source.width;
    let top = source.height;
    let right = -1;
    let bottom = -1;
    for (let y = 0; y < source.height; y++) {
      for (let x = 0; x < source.width; x++) {
        if (pixels.data[(y * source.width + x) * 4 + 3] <= 12) continue;
        left = Math.min(left, x);
        top = Math.min(top, y);
        right = Math.max(right, x);
        bottom = Math.max(bottom, y);
      }
    }
    if (right < left || bottom < top) {
      return { image: source, ready: false };
    }

    const padding = Math.round(Math.max(right - left, bottom - top) * 0.015);
    left = Math.max(0, left - padding);
    top = Math.max(0, top - padding);
    right = Math.min(source.width - 1, right + padding);
    bottom = Math.min(source.height - 1, bottom + padding);
    const width = right - left + 1;
    const height = bottom - top + 1;
    const cropped = document.createElement('canvas');
    cropped.width = width;
    cropped.height = height;
    cropped.getContext('2d').drawImage(
      source,
      left,
      top,
      width,
      height,
      0,
      0,
      width,
      height,
    );
    return { image: cropped, ready: true };
  }

  window.fitMatchStartPoseTracking = async (video, canvas) => {
    const Pose = await loadPose();
    if (typeof Pose !== 'function') {
      throw new Error('Model pelacakan tubuh tidak tersedia.');
    }

    canvas.dataset.error = '';
    canvas.dataset.tracking = 'false';
    let garment = null;
    let garmentCategory = 'top';
    let busy = false;
    let stopped = false;
    let smoothedPoints = null;
    const pose = new Pose({
      locateFile: (file) =>
        `https://cdn.jsdelivr.net/npm/@mediapipe/pose@0.5.1675469404/${file}`,
    });
    pose.setOptions({
      modelComplexity: 0,
      smoothLandmarks: true,
      enableSegmentation: false,
      minDetectionConfidence: 0.55,
      minTrackingConfidence: 0.55,
    });
    pose.onResults((results) => {
      if (stopped) return;
      const bounds = canvas.getBoundingClientRect();
      const width = bounds.width;
      const height = bounds.height;
      if (width <= 0 || height <= 0) return;
      const pixelRatio = Math.max(1, window.devicePixelRatio || 1);
      const canvasWidth = Math.round(width * pixelRatio);
      const canvasHeight = Math.round(height * pixelRatio);
      if (canvas.width !== canvasWidth || canvas.height !== canvasHeight) {
        canvas.width = canvasWidth;
        canvas.height = canvasHeight;
      }
      const context = canvas.getContext('2d');
      context.setTransform(pixelRatio, 0, 0, pixelRatio, 0, 0);
      const result = drawGarment(
        canvas,
        garment,
        garmentCategory,
        results.poseLandmarks,
        video,
        width,
        height,
        smoothedPoints,
      );
      smoothedPoints = result.smoothedPoints;
      canvas.dataset.tracking = String(result.tracked);
    });

    const timer = window.setInterval(async () => {
      if (stopped || busy || video.videoWidth === 0) return;
      busy = true;
      try {
        await pose.send({ image: video });
      } catch (error) {
        canvas.dataset.error = error instanceof Error ? error.message : String(error);
        window.clearInterval(timer);
      } finally {
        busy = false;
      }
    }, 100);

    return {
      setGarment(image, category) {
        garment = image;
        if (category) {
          garmentCategory = category;
        }
      },
      stop() {
        stopped = true;
        window.clearInterval(timer);
        pose.close();
      },
    };
  };

  window.fitmatchCaptureTryOn = function fitmatchCaptureTryOn(video, overlayCanvas) {
    if (!video || video.videoWidth <= 0 || video.videoHeight <= 0) {
      return null;
    }
    const bounds = overlayCanvas.getBoundingClientRect();
    const width = Math.max(1, Math.round(bounds.width || video.videoWidth));
    const height = Math.max(1, Math.round(bounds.height || video.videoHeight));
    const out = document.createElement('canvas');
    out.width = width;
    out.height = height;
    const ctx = out.getContext('2d');

    const scale = Math.max(width / video.videoWidth, height / video.videoHeight);
    const drawW = video.videoWidth * scale;
    const drawH = video.videoHeight * scale;
    const offsetX = (width - drawW) / 2;
    const offsetY = (height - drawH) / 2;

    ctx.save();
    ctx.translate(width, 0);
    ctx.scale(-1, 1);
    ctx.drawImage(video, offsetX, offsetY, drawW, drawH);
    ctx.restore();

    if (overlayCanvas && overlayCanvas.width > 0 && overlayCanvas.height > 0) {
      ctx.drawImage(overlayCanvas, 0, 0, width, height);
    }
    return out.toDataURL('image/png');
  };
})();
