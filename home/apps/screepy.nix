_: {
  programs.screepy = {
    enable = true;
    settings = {
      folders = {
        pictures = "Ekran Görüntüleri";
        videos = "Ekran Kayıtları";
      };
      ocr.languages = [
        "tur"
        "eng"
      ];
    };
  };
}
