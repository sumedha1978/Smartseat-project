import apiClient from "./apiClient";

// Transform function to ensure operator ID is treated as a serial number
const transformUserData = (user) => {
  if (!user) return user;
  return {
    ...user,
    operatorId:
      typeof user.operatorId === "number"
        ? user.operatorId
        : Number(user.operatorId) || 0,
  };
};

class OperatorService {
  // Get all users (Admin only)
  async getAllUsers() {
    try {
      const res = await apiClient.get("users/getusers");

      // Extract users array from various response shapes
      let users = [];
      if (Array.isArray(res.data)) {
        users = res.data.map(transformUserData);
      } else if (typeof res.data === "object" && res.data !== null) {
        const possibleArrays = ["data", "users", "result", "items", "list"];
        for (const key of possibleArrays) {
          if (Array.isArray(res.data[key])) {
            users = res.data[key].map(transformUserData);
            break;
          }
        }
      }

      return { data: users };
    } catch (err) {
      if (!err.response) {
        throw new Error("Network error: Could not connect to the server");
      }
      switch (err.response.status) {
        case 401:
          throw new Error("Unauthorized: Please log in again");
        case 403:
          throw new Error("Access denied: Insufficient permissions");
        case 404:
          throw new Error("Users endpoint not found");
        default:
          throw new Error(
            err.response.data?.message ||
              "Failed to fetch users. Please try again later."
          );
      }
    }
  }

  // Get single user by ID
  async getUserById(id) {
    const res = await apiClient.get(`users/getuser/${id}`);
    return transformUserData(res.data);
  }

  // Add new user
  async addUser(userData) {
    const res = await apiClient.post("users/adduser", userData);
    return res.data;
  }

  // Update user by ID
  async updateUser(id, userData) {
    const res = await apiClient.put(`users/edituser/${id}`, userData);
    return res.data;
  }

  // Delete user
  async deleteUser(id) {
    const res = await apiClient.delete(`users/deleteuser/${id}`);
    return res.status === 204;
  }
}

export default new OperatorService();
