# LM-Commons Documentation Theme Files

This repository contains tooling and theme files to build sub-websites for LM-Commons packages.

LM-Commons uses [Docusaurus](https://docusaurus.io) to build static documentation websites. It is mandatory to understand how Docusaurus works to develop documentation for the package.

## Installation Instructions

To add a documentation website for a package, navigate to the root of your project, download and execute the install-theme scripts:

On Linux/MacOS:

```bash
$ curl -fsSL https://raw.githubusercontent.com/lm-commons/documentation-theme/master/install-theme.sh -o install-theme.sh
$ ./install-theme --install
```

On Windows:

```powershell
> Invoke-WebRequest https://raw.githubusercontent.com/lm-commons/documentation-theme/master/install-theme.ps1 -OutFile install-theme.ps1
> .\install-theme.ps1 -Install
```

Install deletes the `/docs` folder before extracting a fresh copy. If `/docs` is not empty, the script asks you to confirm overwriting it, since that also deletes your own `/docs/docs`, `/docs/blog`, `/docs/projectConfig.js` and `/docs/introduction.md`. Add `--yes` (bash) or `-Force` (PowerShell) to skip that question, for example in automated runs where there is no terminal to answer it.

Then navigate to the `/docs` folder and install Docusaurus using `npm` or `yarn`:

```shell
$ cd docs
$ npm install
or
$ yarn
````

### Updating the theme

To update your local theme from the latest version in [github.com/lm-commons/documentation-theme](https://github.com/LM-Commons/documentation-theme), use the following:

On Linux/MacOS:

```bash
$ ./install-theme --update 
```

On Windows:

```powershell
> .\install-theme.ps1 -Update 
```

This will download the latest version but it will not overwrite the content of the `/docs/docs`, `/docs/blog` and `/docs/packageConfig.js` folders but will overwrite all other folders under `/docs`, including `package.json` and `yarn.lock`.

`docusaurus.config.js` is the exception: if your copy differs from the theme's (line endings aside), both install and update ask whether to **keep** your version, **replace** it with the theme's, or show the **differences** first. Add `--config keep` or `--config replace` (bash), or `-Config Keep` or `-Config Replace` (PowerShell), to answer in advance. When there is no terminal to ask, the script keeps your version and prints a warning.

Both install and update write `docs/.theme-version`, which records the branch and commit hash the theme files were copied from, the mode used and the date (UTC). Commit this file with your project so you can tell which version of the theme it uses.

Before copying anything, the script also updates itself to the version from the same commit and restarts, so the installer always matches the theme it installs. Use `--no-self-update` (bash) or `-NoSelfUpdate` (PowerShell) to keep your local copy of the script unchanged. A script piped straight into the shell has no file to update, so this step is skipped.

Every `yarn start` and `yarn build` (or their `npm run` versions) runs `scripts/check-theme-version.js`. It reads `docs/.theme-version` and, if the branch the theme was installed from has newer commits, prints a warning with the update command. It only warns: when the file is missing, there is no network or GitHub doesn't answer, the check is skipped and start or build carries on as normal.

> [!WARNING]
> Install mode deletes the existing `docs/` folder entirely, including your custom content.

## GitHub Workflows

There are two GitHub Action workflows provided to provide Continuous Integration
and deployment to GitHub Pages.

Copy the GitHub action workflows from the `/docs/github-actions` folder to the 
`/.github/workflows` folder.

- `continuous-integration-docs.yml` performs a test build on push and pull
requests to the `/docs` folder.
- `build-github-pages.yml` will run on manual dispatch to build and deploy to
the `gh_pages` branch of your repository.

## Configuration

Modify the file `packageConfig.js` to set package specific information:

```javascript
const packageConfig = {
  packageName: 'lmc-package-name',  // e.g. lmc-authentication
  title: 'your package name', // e.g. LMC Authentication
  tagline: 'A tagline', // e.g. Authentication for Mezzio applications
  projectName: 'project-name', // the repo name (e.g. lmc-authentication).
};
```
