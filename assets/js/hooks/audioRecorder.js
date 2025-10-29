let AudioRecorder = {
  mounted() {
    this.el.querySelectorAll(".start-button").forEach(el => el.addEventListener("click", () => this.record()));
  },

  async record() {
    const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
    const mediaRecorder = new MediaRecorder(stream, { mimeType: "audio/webm", audioBitsPerSecond: 16000 });

    let chunks = [];
    mediaRecorder.ondataavailable = e => chunks.push(e.data);

    mediaRecorder.onstop = async () => {
      this.pushEventTo(`#${this.el.id}`, "finished-recording", {

      });

      const blob = new Blob(chunks, { type: "audio/webm" });

      const arrayBuffer = await blob.arrayBuffer();
      const binary = Array.from(new Uint8Array(arrayBuffer)); // convert to list of ints

      this.pushEventTo(`#${this.el.id}`, "audio-recording", {
        audio: binary,
        target: this.el.dataset.targetText
      });
    };

    const stopRecording = () => {
      mediaRecorder.stop();
      stream.getTracks().forEach(t => t.stop());
    }

    this.el.querySelector(".stop-button").addEventListener("click", () => stopRecording());

    mediaRecorder.start();

    setTimeout(() => {
      stopRecording();
    }, 5000);
  }
};

export default AudioRecorder;
