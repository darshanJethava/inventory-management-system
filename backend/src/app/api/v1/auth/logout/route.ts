import { successJson } from "@/lib/utils/apiResponse";
import { withApi } from "@/lib/http/withApi";

export const POST = withApi(async () => {
  return successJson({ loggedOut: true }, "Logout successful — discard tokens on the client");
});
