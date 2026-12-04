import apiClient from "./apiClient";

class ComfortService {
  async getOverall() {
    const res = await apiClient.get("/comfort/overall-comfort");
    return res.data;
  }
}

export default new ComfortService();
