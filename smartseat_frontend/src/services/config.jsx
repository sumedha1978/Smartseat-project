const config = {
    serverURL: import.meta.env.VITE_API_URL || "http://13.200.98.202:7000/",
    wsURL: import.meta.env.VITE_WS_URL || "ws://13.200.98.202:7000/",
};

export default config;

