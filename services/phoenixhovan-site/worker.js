// The phoenixhovan.com site Worker (branding/PHOENIXHOVAN-SITE.md). site.js does
// the work; this file hands it the page and the files beside it. The .html,
// .txt and .svg files arrive as text, the .png files as bytes (wrangler.jsonc).
import page from "./index.html";
import notFound from "./not-found.html";
import llms from "./llms.txt";
import favicon from "./favicon.svg";
import favicon48 from "./favicon.png";
import touchIcon from "./apple-touch-icon.png";
import share from "./share.png";
import { createSite } from "./site.js";

const site = createSite({ page, notFound, llms, favicon, favicon48, touchIcon, share });

export default {
  fetch(request) {
    return site.handle(request, Date.now());
  }
};
