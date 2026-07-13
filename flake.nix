{
  description = "Development and CI environment for MARTA Bus Arrivals";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forEachSystem = nixpkgs.lib.genAttrs systems;
    in {
      devShells = forEachSystem (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in {
          ci = pkgs.mkShell {
            packages = [
              pkgs.actionlint
              pkgs.nodejs_22
              pkgs.unzip
              pkgs.zip
              pkgs.qt6.qtdeclarative
              pkgs.kdePackages.kirigami
              pkgs.kdePackages.kpackage
              pkgs.kdePackages.libplasma
              pkgs.kdePackages.plasma-workspace
            ];

            shellHook = ''
              export QML2_IMPORT_PATH="${pkgs.qt6.qtdeclarative}/lib/qt-6/qml:${pkgs.kdePackages.kirigami}/lib/qt-6/qml:${pkgs.kdePackages.libplasma}/lib/qt-6/qml:${pkgs.kdePackages.plasma-workspace}/lib/qt-6/qml''${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}"
            '';
          };
        });
    };
}
