let AudioPlayer = {
  mounted() {
    this.el.addEventListener("click", (e) => {
      let audio = document.getElementById(`audio-element-${this.el.id.split("audio-player-")[1]}`)

      if (!audio) return

      document.querySelectorAll("audio").forEach(el => {
        if (el !== audio) {
          el.pause();
          el.currentTime = 0;
        }
      })

      audio.play()
    })
  }
}

let AudioPlayerAudio = {
  mounted() {
    // Plays a given audio element with a 1-second delay  when `start_audio` event has been pushed from LiveView.
    // Can be used to autoplay audio elements, because some browser block the `autoplay` attribute.
    this.handleEvent("start_audio", ({id}) => {
      if (id === this.el.id) {
        document.querySelectorAll("audio").forEach(el => {
          if (el !== this.el) {
            el.pause()
            el.currentTime = 0
          }
        })

        setTimeout(() => {
          // interaction does not always trigger due to interaction issues
          if (document.userInteracted) {
            this.el.play()
          } else {
            this.el.play()
          }
        }, 1000)
      }
    })

    let id = this.el.getAttribute("phx-target")
    
    this.el.addEventListener("play", (e) => {
      this.pushEventTo(id, "play", {})
    })

    this.el.addEventListener("ended", (e) => {
      this.pushEventTo(id, "ended", {})
    })
  }
}

export default {
  AudioPlayer,
  AudioPlayerAudio
}