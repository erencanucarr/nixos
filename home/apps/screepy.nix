{ osConfig, ... }:
{
  programs.screepy = {
    enable = true;
    settings = {
      folders = {
        inherit (osConfig.ecu.screenshot.folders) pictures videos;
      };
      ocr.languages = [
        "tur"
        "eng"
      ];
    };
  };
}
