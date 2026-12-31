# IosevkaStar

自定义 Iosevka 字体构建仓库。每个顶层目录代表一个字体，其中的 `*.toml` 为自定义构建配置（`[buildPlans.*]`）。

## 目录结构

```
.
├── .github/workflows/build.yml   # CI 构建并发布 Release
├── flake.nix                     # Nix 打包
└── IosevkaStarMono/
    └── IosevkaStarMono.toml
```

## 添加新字体

新建一个顶层目录，放入一个或多个包含 `[buildPlans.*]` 的 `.toml` 文件即可，例如：

```
IosevkaStarSans/
└── IosevkaStarSans.toml
```

GitHub Actions 会自动发现所有顶层目录里的构建计划。`flake.nix` 中的字体是显式列出的，新增字体时在 `mkFonts` 中加一行即可：

```nix
iosevka-star-sans = mkFont "IosevkaStarSans" ./IosevkaStarSans/IosevkaStarSans.toml;
```

## GitHub Actions

- 推送到 `main` 或提交 PR：自动构建，产物在对应 workflow run 的 Artifacts 中（每个构建计划一个 `<Plan>.zip`，包含 TTF / WOFF2 及 CSS）。
- 推送 `v*` 标签（如 `git tag v1.0.0 && git push --tags`）：构建完成后自动创建/更新 GitHub Release 并上传 zip。
- 也可以在 Actions 页面手动触发（`workflow_dispatch`）。

Iosevka 版本固定在 `.github/workflows/build.yml` 的 `IOSEVKA_VERSION` 环境变量中。

## Cachix 缓存

`.github/workflows/nix.yml` 会用 Nix 构建所有字体包，并通过 Cachix 自动推送/拉取缓存。使用前在仓库中配置：

1. 在 [Cachix](https://cachix.org) 创建一个 cache（例如 `iosevka-star`）。
2. 在 GitHub 仓库 `Settings -> Variables` 添加 `CACHIX_CACHE_NAME`，值为 cache 名称。
3. 在 GitHub 仓库 `Settings -> Secrets` 添加 `CACHIX_AUTH_TOKEN`，值为 Cachix 的 auth token。

PR 只拉取缓存不推送；`main` 分支和 `v*` 标签构建后会推送到缓存。

在其他机器上启用该缓存：

```sh
cachix use <cache 名称>
```

## Nix

构建单个字体包：

```sh
nix build .#iosevka-star-mono
```

在 NixOS 中使用（flake input + overlay）：

```nix
{
  inputs.iosevka-star.url = "github:Star0x00/IosevkaStar";

  outputs = { nixpkgs, iosevka-star, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ({ pkgs, ... }: {
          nixpkgs.overlays = [ iosevka-star.overlays.default ];
          fonts.packages = [ pkgs.iosevka-star-mono ];
        })
      ];
    };
  };
}
```

也可以直接引用 package：

```nix
fonts.packages = [
  iosevka-star.packages.${pkgs.stdenv.hostPlatform.system}.iosevka-star-mono
];
```

包名即 `mkFonts` 中的属性名（例如 `iosevka-star-mono`）。
